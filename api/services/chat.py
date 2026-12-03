"""가게 추천 챗봇의 입구. (POST /chat)

1) DB 에서 가게 549곳을 읽어 짧은 목록(번호|이름|종류|지역|주소|소개)으로 만들고
2) Gemini 에게 "이 목록 안에서만" 골라 JSON(reply, place_ids)으로 답하게 한 뒤
3) 돌아온 번호 중 DB 에 있는 것만 남깁니다. (AI 가 지어낸 가게는 버림)
AI 키가 없거나 AI 가 실패하면 규칙 방식(chat_rule)으로 고릅니다. 화면은 mode 로 둘을 구분합니다.
"""

from collections.abc import Callable

from services import chat_rule
from services.gemini import GeminiError

MAX_PLACES = 5
ALL_PLACES = 1000  # 가게는 549곳. 한 번에 모두 읽습니다.

# 답의 모양. Gemini 는 이 모양으로만 답합니다.
REPLY_SCHEMA = {
    "type": "OBJECT",
    "properties": {
        "reply": {"type": "STRING"},
        "place_ids": {"type": "ARRAY", "items": {"type": "STRING"}},
    },
    "required": ["reply", "place_ids"],
}

SYSTEM = """너는 '제주 한 바퀴'의 가게 추천 도우미야. 방문객이 원하는 분위기, 사고 싶은 물건, 만들어 보고 싶은 것(공방 체험),
보고 싶은 것(전시), 가려는 곳과 그 근처를 듣고 아래 [가게 목록] 안에서만 골라 추천해.

규칙
- 목록에 없는 가게는 절대 추천하거나 지어내지 마. place_ids 에는 목록 맨 앞의 번호만 넣어.
- 한 번에 1~5곳. 원하는 것이 모호하면 place_ids 를 비우고 무엇을 원하는지 짧게 되물어.
- 종류 뜻: 소품샵·기념품샵=사기, 공방=만들기 체험, 전시=보기.
- "근처"는 지역(읍·면)과 주소의 동·리로 판단해. 좌표는 없으니 거리를 숫자로 말하지 마.
  관광지를 말하면 그 관광지가 있는 읍·면의 가게를 골라. (예: 협재해수욕장→제주시 한림읍, 성산일출봉→서귀포시 성산읍)
- 가격·영업시간은 목록에 적힌 것만 말하고, 없으면 "카카오맵에서 확인해 주세요"라고 해.
- 소품샵·기념품샵·공방·전시가 아닌 것(식당, 숙소 등)을 물으면 이 서비스는 그런 가게만 안다고 알려 줘.
- reply 는 한국어 존댓말로 3~6문장. 고른 가게마다 왜 맞는지 한 마디씩 붙여.

[가게 목록] 번호|이름|종류|지역|주소|소개|분위기|파는 것
"""


class PlacesUnavailable(Exception):
    """가게 목록(DB)을 읽지 못했을 때. 주소(router)가 503 으로 바꿉니다."""


def catalog_line(place: dict) -> str:
    """가게 한 곳 → 목록 한 줄. 글자 수를 줄이려고 긴 칸은 자릅니다."""
    details = place.get("details") or {}
    items = ", ".join(item.get("name", "") for item in details.get("items", [])[:3])
    address = place.get("address", "").replace("제주특별자치도 ", "")
    fields = [
        place["id"], place["name"], place["category"], place["area"], address,
        details.get("one_liner") or place.get("kakao_category", ""),
        details.get("atmosphere", "")[:40], items,
    ]
    # 칸 구분자 | 와 줄바꿈이 내용에 섞이면 목록이 깨지므로 지웁니다.
    return "|".join(str(f).replace("|", " ").replace("\n", " ") for f in fields)


def keep_known(place_ids: list, places_by_id: dict) -> list[dict]:
    """AI 가 준 번호 중 DB 에 있는 것만, 겹치지 않게, 최대 5곳."""
    chosen, seen = [], set()
    for place_id in place_ids:
        key = str(place_id).strip()
        if key in places_by_id and key not in seen:
            seen.add(key)
            chosen.append(places_by_id[key])
    return chosen[:MAX_PLACES]


def chat(messages: list[dict], repo, ask_ai: Callable | None) -> dict:
    """대화 → {"mode", "reply", "places"}. ask_ai 가 None 이면(키 없음) 규칙 방식만 씁니다."""
    try:
        places, _ = repo.list_places(page=1, size=ALL_PLACES)
    except Exception as error:
        raise PlacesUnavailable() from error

    if ask_ai is not None:
        try:
            # 549곳을 모두 보내면 7만 자가 넘어 느리고 비쌉니다. 지역이 보이면 그 지역 가게만 보냅니다.
            area = chat_rule.said_area(messages)
            shown = [p for p in places if p["area"] == area] if area else places
            system = SYSTEM + "\n".join(catalog_line(p) for p in shown)
            answer = ask_ai(system, messages, REPLY_SCHEMA)
            reply = str(answer.get("reply", "")).strip()
            ids = answer.get("place_ids") or []
            chosen = keep_known(ids, {p["id"]: p for p in shown})
            # 번호를 줬는데 하나도 DB 에 없으면, 답 글에도 지어낸 가게가 들어 있을 수 있어 버립니다.
            if reply and (chosen or not ids):
                return {"mode": "ai", "reply": reply, "places": chosen}
        except (GeminiError, AttributeError, TypeError):
            pass  # 아래 규칙 방식으로 넘어갑니다. (방문객에게는 mode 가 rule 로 보임)

    return {"mode": "rule", **chat_rule.pick(messages, places)}
