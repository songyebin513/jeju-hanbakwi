"""로그인 확인과 GET /me. 진짜 Supabase 대신 verify_token 을 바꿔 끼웁니다."""

import auth
from schemas import User


def test_me_without_token_is_401(client):
    response = client.get("/me")
    assert response.status_code == 401
    assert response.json()["detail"] == "로그인이 필요합니다."


def test_me_with_wrong_token_is_401(client, monkeypatch):
    monkeypatch.setattr(auth, "verify_token", lambda token: None)
    response = client.get("/me", headers={"Authorization": "Bearer wrong-token"})
    assert response.status_code == 401


def test_me_returns_checked_user(client, monkeypatch):
    seen = []

    def fake_verify(token):
        seen.append(token)
        return User(id="user-1", email="me@example.com")

    monkeypatch.setattr(auth, "verify_token", fake_verify)
    response = client.get("/me", headers={"Authorization": "Bearer good-token"})
    assert response.status_code == 200
    assert response.json() == {"id": "user-1", "email": "me@example.com"}
    assert seen == ["good-token"]   # 'Bearer ' 를 떼고 토큰만 넘김


def test_verify_token_without_supabase_settings_is_none():
    # conftest 가 supabase_url 을 비워 두므로, 설정이 없으면 아무도 통과시키지 않습니다.
    assert auth.verify_token("any-token") is None


# ---------- DELETE /me: 계정 삭제 ----------
import pytest  # noqa: E402

from services.consent import CONSENT_VERSION  # noqa: E402


def test_delete_me_requires_login(client, repo):
    assert client.delete("/me").status_code == 401
    assert repo.deleted_users == []


@pytest.mark.usefixtures("logged_in")
def test_delete_me_removes_only_my_records(client, repo):
    repo.add_chat_usage("user-1", True)
    repo.add_chat_usage("user-2", False)
    repo.upsert_consent("user-2", CONSENT_VERSION, False, "2026-12-04T00:00:00+00:00")
    response = client.delete("/me")
    assert response.status_code == 204 and response.content == b""
    assert repo.deleted_users == ["user-1"]
    assert [r["user_id"] for r in repo.chat_usage] == ["user-2"]
    assert ("user-1", CONSENT_VERSION) not in repo.consents
    assert ("user-2", CONSENT_VERSION) in repo.consents


@pytest.mark.usefixtures("logged_in")
def test_delete_me_ignores_other_user_id_in_query(client, repo):
    client.delete("/me?user_id=user-2")
    assert repo.deleted_users == ["user-1"]


@pytest.mark.usefixtures("logged_in")
def test_delete_me_failure_is_503(client, repo):
    repo.fail_delete = True
    response = client.delete("/me")
    assert response.status_code == 503
    assert "계정을 지우지 못했어요" in response.json()["detail"]
