"""관리자 가게 사진 올리기 · 빼기: 관리자만, 허락 확인 · 크기 · 파일 머리 검사, 옛 파일 정리."""

import base64

import pytest

from config import settings

JPEG = b"\xff\xd8\xff\xe0" + b"0" * 100
PNG = b"\x89PNG\r\n\x1a\n" + b"0" * 100


def body(data=JPEG, content_type="image/jpeg", **extra):
    return {
        "image_base64": base64.b64encode(data).decode(), "content_type": content_type,
        "alt": "가게 앞모습", "credit": "가게 주인", "source": "owner", "permission": True, **extra,
    }


@pytest.fixture
def admin(logged_in, monkeypatch):
    monkeypatch.setattr(settings, "admin_emails", ["me@example.com"])


def test_photo_needs_admin(client, logged_in):
    assert client.put("/admin/places/101/photo", json=body()).status_code == 403
    assert client.delete("/admin/places/101/photo").status_code == 403


def test_photo_needs_login(client):
    assert client.put("/admin/places/101/photo", json=body()).status_code == 401


@pytest.mark.usefixtures("admin")
def test_upload_sets_photo_and_saves_file(client, repo):
    res = client.put("/admin/places/101/photo", json=body())
    assert res.status_code == 200
    photo = res.json()["photo"]
    assert photo["src"].startswith("https://") and photo["src"].endswith(".jpg")
    assert photo["source_url"] == photo["src"]
    assert photo["license"] == "가게 제공(허락받음)" and photo["credit"] == "가게 주인"
    path = repo.place_photo_path(photo["src"])
    assert path.startswith("101/") and repo.photo_files[path] == (JPEG, "image/jpeg")
    # 공개 주소에도 같은 사진이 보입니다
    assert client.get("/places/101").json()["photo"] == photo


@pytest.mark.usefixtures("admin")
def test_self_photo_license_and_png(client):
    photo = client.put("/admin/places/101/photo", json=body(PNG, "image/png", source="self")).json()["photo"]
    assert photo["license"] == "직접 촬영" and photo["src"].endswith(".png")


@pytest.mark.usefixtures("admin")
def test_replacing_removes_old_file(client, repo):
    first = client.put("/admin/places/101/photo", json=body()).json()["photo"]
    second = client.put("/admin/places/101/photo", json=body(PNG, "image/png")).json()["photo"]
    assert first["src"] != second["src"]
    assert list(repo.photo_files) == [repo.place_photo_path(second["src"])]


@pytest.mark.usefixtures("admin")
def test_web_photo_is_not_touched(client, repo):
    """공용 · TourAPI 사진(웹 파일)은 버킷 파일이 아니라 지우려 하지 않습니다."""
    assert repo.get_place("104")["photo"]["src"].startswith("/place-photos/")
    assert client.put("/admin/places/104/photo", json=body()).status_code == 200
    assert len(repo.photo_files) == 1


@pytest.mark.usefixtures("admin")
def test_delete_clears_photo_and_file(client, repo):
    client.put("/admin/places/101/photo", json=body())
    res = client.delete("/admin/places/101/photo")
    assert res.status_code == 200 and res.json()["photo"] is None
    assert repo.photo_files == {}
    assert repo.get_place("101") is not None  # 가게는 그대로


@pytest.mark.usefixtures("admin")
@pytest.mark.parametrize("bad", [
    body(permission=False),                         # 허락 확인 안 함
    body(b"<html>not image</html>"),                 # 이름표만 jpeg
    body(JPEG, "image/png"),                         # 형식이 다름
    body(b"\xff\xd8\xff" + b"0" * (3 * 1024 * 1024)),  # 3MB 넘음
    {**body(), "image_base64": "@@@ not base64"},
])
def test_bad_photo_is_422_and_nothing_saved(client, repo, bad):
    res = client.put("/admin/places/101/photo", json=bad)
    assert res.status_code == 422
    assert repo.photo_files == {} and repo.get_place("101")["photo"] is None


@pytest.mark.usefixtures("admin")
@pytest.mark.parametrize("bad", [body(source="kakao"), body(content_type="image/gif"), body(alt=""), body(credit="x" * 51)])
def test_bad_fields_are_422(client, bad):
    assert client.put("/admin/places/101/photo", json=bad).status_code == 422


@pytest.mark.usefixtures("admin")
def test_missing_place_is_404(client):
    assert client.put("/admin/places/nope/photo", json=body()).status_code == 404
    assert client.delete("/admin/places/nope/photo").status_code == 404
