"""가게 추천 챗봇 (POST /chat, services/chat · chat_rule · gemini). docs/api.md 의 약속을 지키는지 확인합니다."""

import httpx
import pytest

import main
from deps import get_chat_ai
from services import chat_rule, gemini
from services.chat import catalog_line
from services.gemini import GeminiError


def ask(client, *texts, roles=None):
    roles = roles or ["user" if i % 2 == 0 else "model" for i in range(len(texts))]
    return client.post("/chat", json={"messages": [{"role": r, "text": t} for r, t in zip(roles, texts)]})


@pytest.fixture
def fake_ai():
    """Gemini 대신 끼우는 가짜. 받은 지시문을 기록하고, answer 에 넣어 둔 답을 돌려줍니다."""
    state = {"answer": None, "error": None, "system": ""}

    def ask_json(system, messages, schema):
        state["system"] = system
        if state["error"]:
            raise state["error"]
        return state["answer"]

    main.app.dependency_overrides[get_chat_ai] = lambda: ask_json
    yield state
    main.app.dependency_overrides.pop(get_chat_ai, None)


# ---------- 규칙 방식 (키 없음) ----------

def test_rule_mode_picks_workshop_in_area(client):
    body = ask(client, "애월에서 만들기 체험 하고 싶어요").json()
    assert body["mode"] == "rule"
    assert [p["name"] for p in body["places"]] == ["귤밭공방"]


def test_rule_mode_asks_back_when_vague(client):
    body = ask(client, "안녕하세요").json()
    assert body["mode"] == "rule" and body["places"] == []
    assert "알려" in body["reply"]


def test_rule_mode_keeps_area_from_earlier_message(client):
    body = ask(client, "구좌에 갈 거예요", "어떤 걸 찾으세요?", "소품 사고 싶어요").json()
    assert [p["name"] for p in body["places"]] == ["바다상점"]


def test_rule_finds_area_from_landmark():
    assert chat_rule.find_area("협재해수욕장 근처") == "제주시 한림읍"
    assert chat_rule.find_area("성산일출봉 갔다가") == "서귀포시 성산읍"
    assert chat_rule.find_area("중문 근처") == "서귀포시 시내"


def test_rule_categories():
    assert chat_rule.find_categories("뭔가 만들어 보고 싶어") == ["공방"]
    assert chat_rule.find_categories("그림 작품 보고 싶어요") == ["전시"]
    assert set(chat_rule.find_categories("선물 사고 싶어요")) == {"소품샵", "기념품샵"}


# ---------- AI 방식 (가짜 Gemini) ----------

def test_ai_mode_keeps_only_places_in_db(client, fake_ai):
    fake_ai["answer"] = {"reply": "귤밭공방을 추천해요.", "place_ids": ["103", "999", "103", "101"]}
    body = ask(client, "애월 근처 체험").json()
    assert body["mode"] == "ai"
    assert [p["id"] for p in body["places"]] == ["103", "101"]  # 지어낸 999 와 겹친 103 은 버림
    # 지시문에 DB 가게 목록이 들어갑니다
    assert "103|귤밭공방|공방|제주시 애월읍" in fake_ai["system"]


def test_ai_gets_only_the_area_catalog_when_area_is_said(client, fake_ai):
    fake_ai["answer"] = {"reply": "구좌 가게예요.", "place_ids": ["102", "101"]}
    body = ask(client, "구좌에 가요", "무엇을 찾으세요?", "소품 추천").json()
    assert "102|바다상점" in fake_ai["system"] and "101|귤빛소품" not in fake_ai["system"]
    assert [p["id"] for p in body["places"]] == ["102"]  # 보내지 않은 지역의 번호는 버림


def test_ai_mode_can_ask_back_without_places(client, fake_ai):
    fake_ai["answer"] = {"reply": "어떤 분위기를 좋아하세요?", "place_ids": []}
    body = ask(client, "추천해 줘").json()
    assert body == {"mode": "ai", "reply": "어떤 분위기를 좋아하세요?", "near": None, "places": []}


def test_ai_made_up_places_fall_back_to_rule(client, fake_ai):
    fake_ai["answer"] = {"reply": "없는가게를 추천해요.", "place_ids": ["999"]}
    body = ask(client, "애월에서 만들기 체험").json()
    assert body["mode"] == "rule" and [p["name"] for p in body["places"]] == ["귤밭공방"]


def test_ai_error_falls_back_to_rule(client, fake_ai):
    fake_ai["error"] = GeminiError("HTTPStatusError")
    body = ask(client, "애월에서 만들기 체험").json()
    assert body["mode"] == "rule"


def test_catalog_line_has_no_broken_separators():
    place = {"id": "1", "name": "가|게", "category": "공방", "area": "제주시 시내", "address": "제주특별자치도 제주시 어딘가",
             "details": {"one_liner": "줄\n바꿈", "atmosphere": "", "items": [{"name": "향수", "price": ""}]}}
    line = catalog_line(place)
    assert "\n" not in line and line.split("|")[1] == "가 게" and line.endswith("|향수")
    assert "제주특별자치도" not in line
    # 전체를 보낼 때는 번호|이름|종류|지역|소개 만
    assert catalog_line(place, brief=True) == "1|가 게|공방|제주시 시내|줄 바꿈"


# ---------- 입력 확인 · 오류 ----------

def test_rejects_bad_messages(client):
    assert ask(client, "안녕", "반가워요", roles=["user", "model"]).status_code == 422  # 마지막이 챗봇
    assert client.post("/chat", json={"messages": []}).status_code == 422
    assert ask(client, "가" * 501).status_code == 422
    assert ask(client, *["말"] * 21, roles=["user"] * 21).status_code == 422


def test_db_error_is_503(client, repo):
    def broken(**kwargs):
        raise RuntimeError("DB 꺼짐")
    repo.list_places = broken
    response = ask(client, "애월 소품")
    assert response.status_code == 503
    assert "가게 목록" in response.json()["detail"]


# ---------- Gemini 연결 (httpx 를 가짜로) ----------

def test_gemini_sends_key_in_header_and_reads_json(monkeypatch):
    sent = {}

    def fake_post(url, headers, json, timeout):
        sent.update(url=url, headers=headers, body=json)
        text = '{"reply": "안녕하세요", "place_ids": ["1"]}'
        return httpx.Response(200, json={"candidates": [{"content": {"parts": [{"text": text}]}}]}, request=httpx.Request("POST", url))

    monkeypatch.setattr(gemini.settings, "gemini_api_key", "test-key")
    monkeypatch.setattr(gemini.httpx, "post", fake_post)
    answer = gemini.ask_json("지시", [{"role": "user", "text": "안녕"}], {"type": "OBJECT"})
    assert answer == {"reply": "안녕하세요", "place_ids": ["1"]}
    assert sent["headers"]["x-goog-api-key"] == "test-key" and "test-key" not in sent["url"]
    assert sent["body"]["contents"] == [{"role": "user", "parts": [{"text": "안녕"}]}]


def test_gemini_busy_model_falls_back_once(monkeypatch):
    called = []

    def fake_post(url, headers, json, timeout):
        called.append(url.split("/models/")[1].split(":")[0])
        if len(called) == 1:
            return httpx.Response(503, json={"error": {"status": "UNAVAILABLE"}}, request=httpx.Request("POST", url))
        text = '{"reply": "가벼운 모델 답", "place_ids": []}'
        return httpx.Response(200, json={"candidates": [{"content": {"parts": [{"text": text}]}}]}, request=httpx.Request("POST", url))

    monkeypatch.setattr(gemini.settings, "gemini_model", "big-model")
    monkeypatch.setattr(gemini.settings, "gemini_fallback_model", "lite-model")
    monkeypatch.setattr(gemini.httpx, "post", fake_post)
    assert gemini.ask_json("지시", [{"role": "user", "text": "안녕"}], {})["reply"] == "가벼운 모델 답"
    assert called == ["big-model", "lite-model"]


def test_gemini_errors_become_gemini_error(monkeypatch):
    def fake_post(url, headers, json, timeout):
        return httpx.Response(429, json={"error": "quota"}, request=httpx.Request("POST", url))

    monkeypatch.setattr(gemini.httpx, "post", fake_post)
    with pytest.raises(GeminiError):
        gemini.ask_json("지시", [{"role": "user", "text": "안녕"}], {})


def test_no_key_means_no_ai():
    assert get_chat_ai() is None
