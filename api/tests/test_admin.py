"""관리자 주소: 관리자만 통과(401 · 403), 가게 검색 · 추가 · 고침 · 삭제."""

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
    assert client.delete("/admin/places/101").status_code == 403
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
def test_admin_delete(client, repo):
    assert client.delete("/admin/places/101").status_code == 204
    assert repo.get_place("101") is None
    assert client.delete("/admin/places/101").status_code == 404
