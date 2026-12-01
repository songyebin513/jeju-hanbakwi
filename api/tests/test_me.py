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
