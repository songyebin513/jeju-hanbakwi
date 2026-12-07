"""커서(이어 받을 위치)를 글자로 만들고 되읽습니다.

커서는 "마지막으로 보낸 줄의 정렬 값"(가게는 [지역, 이름, id], 관광지는 [id])을 JSON 으로 적어 base64 로 감싼 글자입니다.
화면은 뜻을 풀지 않고 받은 그대로 되돌려 보냅니다. 서버만 읽습니다. (docs/api.md 의 cursor)
"""

import base64
import binascii
import json


class InvalidCursor(Exception):
    """못 알아보는 커서 (잘렸거나, 직접 만들었거나, 모양이 다름)"""


def encode(values: list) -> str:
    raw = json.dumps(values, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    return base64.urlsafe_b64encode(raw).decode("ascii").rstrip("=")


def decode(text: str) -> list:
    """커서 글자 → 값 목록. 못 읽으면 InvalidCursor."""
    try:
        padded = text + "=" * (-len(text) % 4)
        values = json.loads(base64.urlsafe_b64decode(padded.encode("ascii")).decode("utf-8"))
    except (binascii.Error, UnicodeError, ValueError):
        raise InvalidCursor() from None
    if not isinstance(values, list):
        raise InvalidCursor()
    return values
