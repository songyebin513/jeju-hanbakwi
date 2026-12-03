"""'근처' 기준이 되는 제주 관광지 표(api/data/landmarks.json)와, 말 속에서 관광지를 찾는 함수.

표는 research/fetch_landmarks.py 가 브이월드 검색으로 좌표를 받아 만든 것입니다. 서버는 이 파일만 읽습니다.
관광지를 더하거나 다른 이름(별칭)을 고치려면 그 스크립트의 표를 고치고 다시 실행합니다.
"""

import json
from functools import lru_cache
from pathlib import Path

DATA = Path(__file__).parent.parent / "data" / "landmarks.json"


@lru_cache
def load() -> list[dict]:
    """[{name, aliases, lat, lng, address}] — 서버가 켜질 때 한 번만 읽습니다."""
    return json.loads(DATA.read_text(encoding="utf-8"))


def find(text: str, landmarks: list[dict] | None = None) -> dict | None:
    """말 속에 나온 관광지. 여러 개면 가장 긴 이름으로 맞은 것("성산일출봉"이 "성산"보다 먼저)."""
    best, best_len = None, 0
    compact = text.replace(" ", "")
    for landmark in landmarks if landmarks is not None else load():
        for word in [landmark["name"], *landmark["aliases"]]:
            key = word.replace(" ", "")
            if key and key in compact and len(key) > best_len:
                best, best_len = landmark, len(key)
    return best
