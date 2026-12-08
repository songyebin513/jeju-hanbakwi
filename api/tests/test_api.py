"""주소별 동작. docs/api.md 의 약속을 지키는지 확인합니다."""


def test_health_and_meta(client):
    assert client.get("/health").json() == {"status": "ok"}
    meta = client.get("/meta").json()
    assert "바다" in meta["themes"]
    assert meta["areas"] == ["제주시", "서귀포시", "동부", "서부"]
    assert "쇼핑" in meta["categories"]


# ---------------------------------------------------------------- 관광지

def test_spots_default_page(client):
    body = client.get("/spots").json()
    assert body["size"] == 20 and body["next_cursor"] is None and "page" not in body
    assert len(body["items"]) == 12
    assert body["total"] == 12
    first = body["items"][0]
    assert set(first) == {"id", "title", "category", "area", "address", "lat", "lng", "image_url", "image_credit", "image_source_url", "overview", "one_liner", "theme_tags", "indoor"}


def test_spots_cursor_walk(client):
    ids, cursor, calls = [], None, 0
    while True:
        params = {"size": 5, **({"cursor": cursor} if cursor else {})}   # 첫 요청에는 cursor 없음
        body = client.get("/spots", params=params).json()
        ids += [s["id"] for s in body["items"]]
        calls += 1
        cursor = body["next_cursor"]
        if cursor is None:
            break
    assert ids == list(range(1, 13)) and calls == 3 and body["total"] == 12   # 겹침 · 빠짐 없이 전체


def test_spots_bad_query_is_rejected(client):
    assert client.get("/spots", params={"size": 0}).status_code == 422
    assert client.get("/spots", params={"size": 51}).status_code == 422
    assert client.get("/spots", params={"cursor": "x" * 301}).status_code == 422
    for bad in ["nope", "e30", "WyJhIl0", "W10"]:
        assert client.get("/spots", params={"cursor": bad}).status_code == 400, bad


def test_spot_detail_and_404(client):
    assert client.get("/spots/1").json()["title"] == "성산일출봉"
    missing = client.get("/spots/9999")
    assert missing.status_code == 404
    assert "detail" in missing.json()


# ---------------------------------------------------------------- CORS

def test_localhost_any_port_only_outside_vercel():
    """배포(Vercel)에서는 localhost 아무 포트나 허락하지 않습니다. 개발 중에는 허락합니다(Flutter 웹 포트가 바뀜)."""
    import re

    from config import localhost_origin_regex

    assert localhost_origin_regex(on_vercel=True) is None
    pattern = localhost_origin_regex(on_vercel=False)
    assert re.fullmatch(pattern, "http://localhost:53123")
    assert re.fullmatch(pattern, "http://127.0.0.1:3000")
    assert not re.fullmatch(pattern, "http://evil.com")
    assert not re.fullmatch(pattern, "http://localhost.evil.com")


def test_docs_closed_on_vercel(monkeypatch):
    """배포(Vercel)에서는 주소 목록 화면(/docs · /openapi.json)을 닫습니다. 로컬에서는 열립니다."""
    import importlib

    import config
    import main
    from fastapi.testclient import TestClient

    try:
        monkeypatch.setenv("VERCEL", "1")
        importlib.reload(config)
        importlib.reload(main)
        deployed = TestClient(main.app)
        assert deployed.get("/docs").status_code == 404
        assert deployed.get("/openapi.json").status_code == 404
        assert deployed.get("/health").status_code == 200
    finally:
        monkeypatch.delenv("VERCEL", raising=False)
        importlib.reload(config)
        importlib.reload(main)
    local = TestClient(main.app)
    assert local.get("/docs").status_code == 200
