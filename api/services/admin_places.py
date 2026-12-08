"""관리자의 가게 추가 · 고침 · 숨김. (routers/admin.py 가 부르고, DB 는 repo 가 만집니다)

가게 목록·검색은 공개 주소(GET /places)와 같은 repo.list_places 를 그대로 씁니다.
화면이 보낸 값은 믿지 않고 여기서 한 번 더 확인합니다. (지역은 정해진 13곳만)
"""

import uuid
from datetime import datetime, timezone

from schemas import PlaceInput
from services.place_areas import PLACE_AREAS


# 제주도와 딸린 섬(우도 · 마라도 · 추자도)이 들어가는 넉넉한 사각형. 이 밖의 좌표는 오타로 보고 막습니다.
# 웹의 JEJU_BOUNDS(lib/admin.ts)와 같은 값이어야 합니다.
JEJU_LAT = (33.0, 34.0)
JEJU_LNG = (126.0, 127.0)
OUTSIDE_JEJU = "좌표가 제주 밖이에요. 위도 33.0~34.0, 경도 126.0~127.0 안의 값을 넣어 주세요."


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
    if data.lat is not None and data.lng is not None:
        if not (JEJU_LAT[0] <= data.lat <= JEJU_LAT[1] and JEJU_LNG[0] <= data.lng <= JEJU_LNG[1]):
            raise InvalidPlace(OUTSIDE_JEJU)
    elif data.lat is not None or data.lng is not None:
        raise InvalidPlace("위도와 경도는 둘 다 넣거나 둘 다 비워 주세요.")
    # 링크는 https 만 받습니다. 왜: "javascript:" 같은 주소가 들어가면 누르는 사람의 화면에서 코드가 돌 수 있습니다.
    kakao_url = data.kakao_url.strip()
    if kakao_url and not kakao_url.lower().startswith("https://"):
        raise InvalidPlace("카카오맵 링크는 https:// 로 시작해야 해요.")
    row = data.model_dump()
    row["name"] = name
    row["kakao_url"] = kakao_url
    return row


def validate(data: PlaceInput) -> dict:
    """저장하지 않고 값만 확인합니다. (관리자 AI 가 변경안에 문제가 있는지 미리 보려고) 잘못이면 InvalidPlace."""
    return _fields(data)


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
