"""관리자 주소: 관리자만 통과(401 · 403), 가게 검색 · 추가 · 고침 · 숨김(지우지 않음)."""

import pytest

from config import settings

NEW = {"name": "새 소품샵", "category": "소품샵", "area": "제주시 애월읍", "address": "제주 어딘가 1"}


@pytest.fixture
def admin(logged_in, monkeypatch):
    """logged_in 의 user-1(me@example.com)을 관리자로 만듭니다."""
    monkeypatch.setattr(settings, "admin_emails", ["me@example.com"])


def test_admin_needs_login(client):
    assert client.get("/admin/places").status_code == 401
    assert client.post("/admin/places", json=NEW).status_code == 401


@pytest.mark.usefixtures("logged_in")
def test_non_admin_is_403_everywhere(client, repo):
    before = len(repo.places)
    assert client.get("/admin/places").status_code == 403
    assert client.post("/admin/places", json=NEW).status_code == 403
    assert client.put("/admin/places/101", json=NEW).status_code == 403
    assert client.put("/admin/places/101/hidden", json={"hidden": True}).status_code == 403
    assert not repo.get_place("101", include_hidden=True)["hidden"]
    assert len(repo.places) == before


@pytest.mark.usefixtures("logged_in")
def test_empty_admin_list_means_nobody_is_admin(client, monkeypatch):
    monkeypatch.setattr(settings, "admin_emails", [])
    assert client.get("/admin/places").status_code == 403


@pytest.mark.usefixtures("admin")
def test_admin_search_and_filter(client):
    body = client.get("/admin/places", params={"q": "귤"}).json()
    assert {p["id"] for p in body["items"]} == {"101", "103"} and body["total"] == 2
    body = client.get("/admin/places", params={"category": "전시"}).json()
    assert [p["id"] for p in body["items"]] == ["104"]
    body = client.get("/admin/places", params={"size": 2, "page": 2}).json()
    assert len(body["items"]) == 2 and body["total"] == 4


@pytest.mark.usefixtures("admin")
def test_admin_create_then_public_sees_it(client):
    response = client.post("/admin/places", json=NEW)
    assert response.status_code == 201
    created = response.json()
    assert created["id"].startswith("manual-") and created["name"] == "새 소품샵"
    assert client.get(f"/places/{created['id']}").status_code == 200


@pytest.mark.usefixtures("admin")
@pytest.mark.parametrize("change", [
    {"area": "서울시 강남구"},      # 정해진 13곳이 아님
    {"category": "카페"},           # 4가지가 아님
    {"name": ""},                    # 빈 이름
    {"name": "   "},                 # 공백만
    {"lat": 120},                    # 위도 범위 밖
    {"lat": 37.5, "lng": 127.0},     # 서울(제주 밖)
    {"lat": 33.4, "lng": 129.0},     # 경도가 제주 밖
    {"lat": 33.4},                   # 위도만 있음
    {"kakao_url": "javascript:alert(1)"},           # 누르면 코드가 도는 링크
    {"kakao_url": "http://place.map.kakao.com/1"},  # https 가 아님
])
def test_admin_create_rejects_bad_values(client, repo, change):
    before = len(repo.places)
    assert client.post("/admin/places", json={**NEW, **change}).status_code == 422
    assert len(repo.places) == before


@pytest.mark.usefixtures("admin")
def test_admin_update(client, repo):
    response = client.put("/admin/places/101", json={**NEW, "name": "고친 이름", "details": {"one_liner": "한 줄"}})
    assert response.status_code == 200
    assert response.json()["name"] == "고친 이름" and response.json()["details"]["one_liner"] == "한 줄"
    assert repo.get_place("101")["name"] == "고친 이름"
    assert client.put("/admin/places/nope", json=NEW).status_code == 404


@pytest.mark.usefixtures("admin")
def test_hide_keeps_the_row_and_removes_it_from_public(client, repo):
    before = len(repo.places)
    response = client.put("/admin/places/101/hidden", json={"hidden": True})
    assert response.status_code == 200 and response.json()["hidden"] is True
    assert len(repo.places) == before                                   # 지우지 않음
    assert client.get("/places/101").status_code == 404                  # 공개 상세에서 빠짐
    public_ids = {p["id"] for p in client.get("/places").json()["items"]}
    assert "101" not in public_ids and client.get("/places").json()["total"] == before - 1
    assert sum(a["count"] for a in client.get("/places/areas").json()["items"]) == before - 1   # 지역 지도에서도 빠짐
    assert "hidden" not in client.get("/places").json()["items"][0]                              # 공개 응답 모양은 그대로


@pytest.mark.usefixtures("admin")
def test_hidden_place_is_not_nearby_and_still_listed_for_admin(client):
    client.put("/admin/places/101/hidden", json={"hidden": True})
    near = client.get("/places/nearby", params={"lat": 33.464, "lng": 126.3115, "radius_km": 5}).json()
    assert "101" not in {p["id"] for p in near["items"]}
    admin_list = client.get("/admin/places").json()
    assert admin_list["total"] == 4
    assert next(p for p in admin_list["items"] if p["id"] == "101")["hidden"] is True


@pytest.mark.usefixtures("admin")
def test_unhide_brings_it_back(client):
    client.put("/admin/places/101/hidden", json={"hidden": True})
    assert client.put("/admin/places/101/hidden", json={"hidden": False}).json()["hidden"] is False
    assert client.get("/places/101").status_code == 200


@pytest.mark.usefixtures("admin")
def test_hide_unknown_place_is_404_and_delete_is_gone(client):
    assert client.put("/admin/places/nope/hidden", json={"hidden": True}).status_code == 404
    assert client.delete("/admin/places/101").status_code == 405   # 진짜 삭제 주소는 없습니다


@pytest.mark.usefixtures("admin")
def test_outside_jeju_message_and_edge_points_inside(client):
    response = client.post("/admin/places", json={**NEW, "lat": 37.5, "lng": 127.0})
    assert response.status_code == 422 and "제주 밖" in response.json()["detail"]
    assert client.put("/admin/places/101", json={**NEW, "lat": 37.5, "lng": 127.0}).status_code == 422
    # 제주 안(마라도 · 우도 · 추자도 근처)은 통과, 좌표를 비우는 것도 통과
    for lat, lng in [(33.114, 126.267), (33.505, 126.953), (33.95, 126.30)]:
        assert client.post("/admin/places", json={**NEW, "lat": lat, "lng": lng}).status_code == 201
    assert client.post("/admin/places", json=NEW).status_code == 201
