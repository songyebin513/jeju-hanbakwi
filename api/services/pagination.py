"""목록을 커서 방식으로 한 묶음씩 돌려줍니다. (GET /places · GET /spots)

쪽 번호(offset)는 받는 사이 목록이 바뀌면 겹치거나 빠집니다. 커서는 "마지막으로 받은 줄 다음부터"라서 그렇지 않습니다.
방법: 요청한 개수보다 한 줄 더 읽어 보고, 남은 줄이 있으면(= 더 있으면) 마지막 줄의 위치를 next_cursor 로 줍니다.
next_cursor 가 None 이면 마지막입니다.
"""

from services import cursor as cursor_codec
from services.cursor import InvalidCursor

BAD_CURSOR = "cursor 가 올바르지 않아요. 처음부터 다시 불러 주세요."
MAX_PART = 200  # 커서에 든 글자 하나의 최대 길이 (이름 · id). 터무니없이 긴 값은 직접 만든 커서로 봅니다.


def _place_key(text: str) -> list[str]:
    key = cursor_codec.decode(text)
    if len(key) != 3 or not all(isinstance(v, str) and len(v) <= MAX_PART for v in key):
        raise InvalidCursor()
    return key


def _spot_key(text: str) -> int:
    key = cursor_codec.decode(text)
    if len(key) != 1 or not isinstance(key[0], int) or isinstance(key[0], bool):
        raise InvalidCursor()
    return key[0]


def places_page(repo, category, area, q, size: int, cursor: str | None) -> dict:
    after = _place_key(cursor) if cursor else None
    rows, total = repo.page_places(category=category, area=area, q=q, limit=size + 1, after=after)
    has_more = len(rows) > size
    rows = rows[:size]
    next_cursor = cursor_codec.encode([rows[-1]["area"], rows[-1]["name"], rows[-1]["id"]]) if has_more else None
    return {"items": rows, "total": total, "next_cursor": next_cursor, "size": size}


def spots_page(repo, size: int, cursor: str | None) -> dict:
    after_id = _spot_key(cursor) if cursor else None
    rows, total = repo.page_spots(limit=size + 1, after_id=after_id)
    has_more = len(rows) > size
    rows = rows[:size]
    next_cursor = cursor_codec.encode([rows[-1]["id"]]) if has_more else None
    return {"items": rows, "total": total, "next_cursor": next_cursor, "size": size}
