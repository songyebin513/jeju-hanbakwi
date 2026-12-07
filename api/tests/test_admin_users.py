"""관리자의 사용자 이용 정지 · 해제, 그리고 정지된 사용자가 막히는지."""

import pytest

import auth
from config import settings
from schemas import User


@pytest.fixture
def admin(logged_in, monkeypatch):
    """logged_in 의 user-1(me@example.com)을 관리자로 만듭니다."""
    monkeypatch.setattr(settings, "admin_emails", ["me@example.com"])


def test_users_need_login(client):
    assert client.get("/admin/users").status_code == 401
    assert client.put("/admin/users/user-2/suspension", json={"suspended": True}).status_code == 401


@pytest.mark.usefixtures("logged_in")
def test_non_admin_cannot_manage_users(client, repo):
    assert client.get("/admin/users").status_code == 403
    assert client.put("/admin/users/user-2/suspension", json={"suspended": True}).status_code == 403
    assert repo.suspensions == {}


@pytest.mark.usefixtures("admin")
def test_list_search_and_newest_first(client):
    body = client.get("/admin/users").json()
    assert [u["id"] for u in body["items"]] == ["user-3", "user-2", "user-1"] and body["total"] == 3
    assert [u["id"] for u in client.get("/admin/users", params={"q": "LEE"}).json()["items"]] == ["user-3"]  # 대소문자 무시
    assert client.get("/admin/users", params={"q": "없는사람"}).json()["total"] == 0
    assert len(client.get("/admin/users", params={"size": 2, "page": 2}).json()["items"]) == 1


@pytest.mark.usefixtures("admin")
def test_suspend_then_unsuspend(client, repo):
    response = client.put("/admin/users/user-2/suspension", json={"suspended": True, "reason": "도배"})
    assert response.status_code == 200
    assert response.json()["suspended"] is True and response.json()["reason"] == "도배"
    assert len(repo.auth_users) == 3                                  # 사용자를 지우지 않음
    only = client.get("/admin/users", params={"suspended_only": True}).json()
    assert [u["id"] for u in only["items"]] == ["user-2"]
    response = client.put("/admin/users/user-2/suspension", json={"suspended": False})
    assert response.json()["suspended"] is False and response.json()["reason"] == ""
    assert client.get("/admin/users", params={"suspended_only": True}).json()["total"] == 0


@pytest.mark.usefixtures("admin")
def test_cannot_suspend_self_or_other_admin_or_unknown(client, repo, monkeypatch):
    assert client.put("/admin/users/user-1/suspension", json={"suspended": True}).status_code == 409
    monkeypatch.setattr(settings, "admin_emails", ["me@example.com", "kim@example.com"])
    assert client.put("/admin/users/user-2/suspension", json={"suspended": True}).status_code == 409
    assert client.put("/admin/users/nobody/suspension", json={"suspended": True}).status_code == 404
    assert repo.suspensions == {}


@pytest.mark.usefixtures("admin")
def test_reason_too_long_is_422(client):
    assert client.put("/admin/users/user-2/suspension", json={"suspended": True, "reason": "가" * 201}).status_code == 422


def test_suspended_user_is_blocked_everywhere_and_unsuspend_restores(client, repo, monkeypatch):
    """진짜 로그인 확인(auth.get_current_user)을 통과시켜, 정지가 토큰 주인 id 로 막히는지 봅니다."""
    monkeypatch.setattr(auth, "verify_token", lambda token: User(id="user-2", email="kim@example.com"))
    headers = {"Authorization": "Bearer t"}
    assert client.get("/me", headers=headers).status_code == 200
    repo.suspend_user("user-2", "도배")
    for response in (client.get("/me", headers=headers), client.get("/chat/quota", headers=headers), client.delete("/me", headers=headers)):
        assert response.status_code == 403 and response.json()["detail"] == "이용이 정지된 계정입니다."
    assert repo.deleted_users == []                                    # 정지된 사람의 요청은 일을 시작하지도 못함
    repo.unsuspend_user("user-2")
    assert client.get("/me", headers=headers).status_code == 200


def test_suspension_of_one_user_does_not_block_another(client, repo, monkeypatch):
    monkeypatch.setattr(auth, "verify_token", lambda token: User(id="user-3", email="lee@example.com"))
    repo.suspend_user("user-2", "")
    assert client.get("/me", headers={"Authorization": "Bearer t"}).status_code == 200
