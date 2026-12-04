"""개인정보 동의: GET · PUT /me/consent 와 챗봇 문지기."""

import pytest

from services.consent import CONSENT_VERSION

CHAT_BODY = {"messages": [{"role": "user", "text": "애월 소품샵 알려 주세요"}]}


def test_consent_requires_login(client):
    assert client.get("/me/consent").status_code == 401
    assert client.put("/me/consent", json={"version": CONSENT_VERSION}).status_code == 401


@pytest.mark.usefixtures("logged_in")
def test_not_agreed_yet(client, repo):
    repo.consents.clear()
    body = client.get("/me/consent").json()
    assert body == {"version": CONSENT_VERSION, "agreed": False, "marketing": False, "agreed_at": None}


@pytest.mark.usefixtures("logged_in")
def test_agree_records_version_and_time(client, repo):
    repo.consents.clear()
    response = client.put("/me/consent", json={"version": CONSENT_VERSION, "marketing": True})
    assert response.status_code == 200
    body = response.json()
    assert body["agreed"] is True and body["marketing"] is True and body["agreed_at"]
    assert repo.consents[("user-1", CONSENT_VERSION)]["marketing"] is True
    assert client.get("/me/consent").json()["agreed"] is True


@pytest.mark.usefixtures("logged_in")
def test_resave_keeps_first_time_and_changes_marketing(client, repo):
    repo.consents.clear()
    first = client.put("/me/consent", json={"version": CONSENT_VERSION, "marketing": True}).json()
    second = client.put("/me/consent", json={"version": CONSENT_VERSION, "marketing": False}).json()
    assert second["agreed_at"] == first["agreed_at"]
    assert second["marketing"] is False


@pytest.mark.usefixtures("logged_in")
def test_wrong_version_is_409_and_not_saved(client, repo):
    repo.consents.clear()
    response = client.put("/me/consent", json={"version": "1999-01-01"})
    assert response.status_code == 409
    assert repo.consents == {}


@pytest.mark.usefixtures("logged_in")
def test_old_version_consent_does_not_count(client, repo):
    repo.consents.clear()
    repo.upsert_consent("user-1", "2020-01-01", False, "2020-01-01T00:00:00+00:00")
    assert client.get("/me/consent").json()["agreed"] is False


@pytest.mark.usefixtures("logged_in")
def test_other_users_consent_is_not_mine(client, repo):
    repo.consents.clear()
    repo.upsert_consent("user-2", CONSENT_VERSION, True, "2026-12-04T00:00:00+00:00")
    assert client.get("/me/consent").json()["agreed"] is False


@pytest.mark.usefixtures("logged_in")
def test_body_user_id_is_ignored(client, repo):
    repo.consents.clear()
    client.put("/me/consent", json={"version": CONSENT_VERSION, "user_id": "user-2"})
    assert list(repo.consents) == [("user-1", CONSENT_VERSION)]


@pytest.mark.usefixtures("logged_in")
def test_chat_blocked_without_consent(client, repo):
    repo.consents.clear()
    assert client.post("/chat", json=CHAT_BODY).status_code == 403
    assert client.get("/chat/quota").status_code == 403
    assert repo.chat_usage == []   # 막힌 요청은 사용 횟수에 안 셈


@pytest.mark.usefixtures("logged_in")
def test_chat_works_after_consent(client, repo):
    repo.consents.clear()
    client.put("/me/consent", json={"version": CONSENT_VERSION})
    assert client.post("/chat", json=CHAT_BODY).status_code == 200


def test_places_browse_needs_no_consent(client):
    assert client.get("/places").status_code == 200
