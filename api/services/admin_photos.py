"""관리자의 가게 사진 올리기 · 빼기. (routers/admin.py 가 부르고, 파일 저장과 DB 는 repo 가 만집니다)

가게 주인에게 허락받은 사진(owner)이나 직접 찍은 사진(self)만 받습니다. 남의 사진은 저작권이 있어 받지 않습니다.
화면이 보낸 값은 믿지 않고, 파일 크기와 파일 머리(진짜 그 형식인지)를 여기서 한 번 더 확인합니다.
"""

import base64
import binascii
import uuid
from datetime import datetime, timezone

from schemas import PhotoUpload
from services.admin_places import NotFound

MAX_BYTES = 3 * 1024 * 1024  # 서버 배포 환경(Vercel)의 요청 크기 한도(4.5MB) 안에 base64 로 들어가도록
LICENSE = {"owner": "가게 제공(허락받음)", "self": "직접 촬영"}
EXT = {"image/jpeg": "jpg", "image/png": "png", "image/webp": "webp"}


class InvalidPhoto(Exception):
    """받을 수 없는 사진 (message 를 화면에 그대로 보여 줍니다)"""


def _matches(data: bytes, content_type: str) -> bool:
    """파일 첫머리로 형식을 확인합니다. 왜: 이름표만 사진이고 속은 다른 파일(예: html)인 것을 막으려고."""
    if content_type == "image/jpeg":
        return data.startswith(b"\xff\xd8\xff")
    if content_type == "image/png":
        return data.startswith(b"\x89PNG\r\n\x1a\n")
    return data[:4] == b"RIFF" and data[8:12] == b"WEBP"


def _decode(body: PhotoUpload) -> bytes:
    if not body.permission:
        raise InvalidPhoto("가게에 허락받았거나 직접 찍은 사진만 올릴 수 있어요. 확인 칸을 눌러 주세요.")
    try:
        data = base64.b64decode(body.image_base64, validate=True)
    except (binascii.Error, ValueError):
        raise InvalidPhoto("사진 파일을 읽지 못했어요. 다시 골라 주세요.")
    if not data:
        raise InvalidPhoto("빈 파일이에요.")
    if len(data) > MAX_BYTES:
        raise InvalidPhoto("사진은 3MB 이하만 올릴 수 있어요.")
    if not _matches(data, body.content_type):
        raise InvalidPhoto("JPG · PNG · WEBP 사진만 올릴 수 있어요.")
    return data


def _remove_old(repo, photo: dict | None) -> None:
    """전에 관리자가 올린 사진(버킷 파일)이면 지웁니다. 공용 · TourAPI 사진(/place-photos/…)은 웹 파일이라 그대로."""
    path = repo.place_photo_path(photo["src"]) if photo else None
    if path:
        repo.remove_place_photo(path)


def upload_photo(repo, place_id: str, body: PhotoUpload) -> dict:
    place = repo.get_place(place_id, include_hidden=True)
    if place is None:
        raise NotFound()
    data = _decode(body)
    old = place.get("photo")  # 고치기 전에 잡아 둡니다(고친 뒤에 읽으면 새 사진이 나올 수 있음)
    path = f"{place_id}/{uuid.uuid4().hex}.{EXT[body.content_type]}"
    url = repo.upload_place_photo(path, data, body.content_type)
    photo = {"src": url, "alt": body.alt.strip(), "credit": body.credit.strip(), "license": LICENSE[body.source], "source_url": url}
    updated = repo.update_place(place_id, {"photo": photo, "updated_at": datetime.now(timezone.utc).isoformat()})
    # 새 사진을 저장한 뒤에 옛 파일을 지웁니다(저장이 실패하면 옛 사진이 남도록)
    _remove_old(repo, old)
    return updated


def remove_photo(repo, place_id: str) -> dict:
    place = repo.get_place(place_id, include_hidden=True)
    if place is None:
        raise NotFound()
    old = place.get("photo")
    updated = repo.update_place(place_id, {"photo": None, "updated_at": datetime.now(timezone.utc).isoformat()})
    _remove_old(repo, old)
    return updated
