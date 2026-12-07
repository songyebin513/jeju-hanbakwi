"""관리자의 가게 추가 · 고침 · 숨김. (routers/admin.py 가 부르고, DB 는 repo 가 만집니다)

가게 목록·검색은 공개 주소(GET /places)와 같은 repo.list_places 를 그대로 씁니다.
화면이 보낸 값은 믿지 않고 여기서 한 번 더 확인합니다. (지역은 정해진 13곳만)
"""

import uuid
from datetime import datetime, timezone

from schemas import PlaceInput
from services.place_areas import PLACE_AREAS


class NotFound(Exception):
    """그 id 의 가게가 없음"""


class InvalidPlace(Exception):
    """허용하지 않는 값 (message 를 화면에 그대로 보여 줍니다)"""


def _fields(data: PlaceInput) -> dict:
    if data.area not in PLACE_AREAS:
        raise InvalidPlace("지역은 목록에 있는 13곳 중에서 골라 주세요.")
    name = data.name.strip()
    if not name:
        raise InvalidPlace("가게 이름을 입력해 주세요.")
    row = data.model_dump()
    row["name"] = name
    return row


def create_place(repo, data: PlaceInput) -> dict:
    # 카카오맵 번호와 겹치지 않도록 "manual-" 로 시작하는 번호를 새로 만듭니다.
    row = {"id": f"manual-{uuid.uuid4().hex[:10]}", **_fields(data)}
    return repo.create_place(row)


def update_place(repo, place_id: str, data: PlaceInput) -> dict:
    fields = {**_fields(data), "updated_at": datetime.now(timezone.utc).isoformat()}
    place = repo.update_place(place_id, fields)
    if place is None:
        raise NotFound()
    return place


def set_hidden(repo, place_id: str, hidden: bool) -> dict:
    """가게를 지우지 않고 숨기거나 다시 보이게 합니다. 되돌릴 수 있습니다."""
    place = repo.update_place(place_id, {"hidden": hidden, "updated_at": datetime.now(timezone.utc).isoformat()})
    if place is None:
        raise NotFound()
    return place
