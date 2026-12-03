"""가게 추천 챗봇의 입구. (POST /chat)

1) DB 에서 가게 549곳을 읽어 짧은 목록(번호|이름|종류|지역|주소|소개)으로 만들고
   - 기준점(말 속 관광지 · 내 위치)이 있으면 그 점에서 가까운 가게만, 거리(km)를 붙여 보냅니다
2) Gemini 에게 "이 목록 안에서만" 골라 JSON(reply, place_ids)으로 답하게 한 뒤
3) 돌아온 번호 중 DB 에 있는 것만 남깁니다. (AI 가 지어낸 가게는 버림)
AI 키가 없거나 AI 가 실패하면 규칙 방식(chat_rule)으로 고릅니다. 화면은 mode 로 둘을 구분합니다.
"""

import logging
from collections.abc import Callable

from services import chat_rule, geo, landmarks
from services.gemini import GeminiError

logger = logging.getLogger(__name__)

MAX_PLACES = 5
ALL_PLACES = 1000  # 가게는 549곳. 한 번에 모두 읽습니다.
# 기준점이 있을 때 AI 에 보낼 가게: 이 거리 안에서 가까운 순으로 이만큼. (가게가 드문 곳도 고를 거리가 남게)
NEAR_RADIUS_KM = 15
NEAR_LIMIT = 40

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
- [기준점]이 있으면 목록은 그 점에서 가까운 순이고 마지막 칸이 직선 거리(km)야. 조건에 맞는 것 중 가까운 곳을 먼저 고르고,
  "약 1.2km"처럼 거리를 말해도 돼. 기준점이 "내 위치"면 "지금 계신 곳에서"라고 말해.
- [기준점]이 없으면 "근처"는 지역(읍·면)과 주소의 동·리로 판단하고 거리를 숫자로 말하지 마.
  관광지를 말하면 그 관광지가 있는 읍·면의 가게를 골라. (예: 협재해수욕장→제주시 한림읍, 성산일출봉→서귀포시 성산읍)
- 가격·영업시간은 목록에 적힌 것만 말하고, 없으면 "카카오맵에서 확인해 주세요"라고 해.
- 소품샵·기념품샵·공방·전시가 아닌 것(식당, 숙소 등)을 물으면 이 서비스는 그런 가게만 안다고 알려 줘.
- reply 는 한국어 존댓말로 3~6문장. 고른 가게마다 왜 맞는지 한 마디씩 붙여.
- reply 에는 가게 번호를 쓰지 말고 이름만 써. (번호는 place_ids 에만)

[가게 목록] 번호|이름|종류|지역|주소|소개|분위기|파는 것(|거리)  (지역도 기준점도 모를 때는 번호|이름|종류|지역|소개 만)
"""


class PlacesUnavailable(Exception):
    """가게 목록(DB)을 읽지 못했을 때. 주소(router)가 503 으로 바꿉니다."""


def catalog_line(place: dict, brief: bool = False) -> str:
    """가게 한 곳 → 목록 한 줄. 글자 수를 줄이려고 긴 칸은 자릅니다.
    brief: 549곳을 모두 보낼 때. 주소 · 분위기 · 파는 것을 빼서 무료 사용 한도(분당 글자 수)를 넘지 않게 합니다."""
    details = place.get("details") or {}
    items = ", ".join(item.get("name", "") for item in details.get("items", [])[:3])
    address = place.get("address", "").replace("제주특별자치도 ", "")
    fields = [
        place["id"], place["name"], place["category"], place["area"], address,
        details.get("one_liner") or place.get("kakao_category", ""),
        details.get("atmosphere", "")[:40], items,
    ]
    if brief:
        fields = fields[:4] + fields[5:6]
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


def reference_point(messages: list[dict], location: dict | None, table: list[dict] | None = None) -> dict | None:
    """거리를 잴 기준점 {name, kind, lat, lng} 또는 None.
    순서: 마지막 말의 관광지 → 내 위치(마지막 말에 지역 이름이 없을 때만) → 앞선 말의 관광지.
    "애월 소품샵"처럼 지역을 콕 집으면 내 위치보다 그 지역이 우선입니다."""
    said = [m["text"] for m in messages if m["role"] == "user"]
    landmark = landmarks.find(said[-1], table)
    if landmark is None and chat_rule.find_area(said[-1]):
        return None
    if landmark is None and location and geo.in_jeju(location["lat"], location["lng"]):
        return {"name": "내 위치", "kind": "location", "lat": location["lat"], "lng": location["lng"]}
    landmark = landmark or landmarks.find(" ".join(said[:-1]), table)
    if landmark is None:
        return None
    return {"name": landmark["name"], "kind": "landmark", "lat": landmark["lat"], "lng": landmark["lng"]}


def chat(messages: list[dict], repo, ask_ai: Callable | None, location: dict | None = None) -> dict:
    """대화 → {"mode", "reply", "near", "places"}. ask_ai 가 None 이면(키 없음) 규칙 방식만 씁니다.
    location: 방문객이 켠 "내 위치"(없으면 None). 저장하지 않고, AI 에는 좌표 대신 거리만 보냅니다."""
    try:
        places, _ = repo.list_places(page=1, size=ALL_PLACES)
    except Exception as error:
        raise PlacesUnavailable() from error

    ref = reference_point(messages, location)
    near_places = geo.nearby(places, ref["lat"], ref["lng"], NEAR_RADIUS_KM, NEAR_LIMIT)[0] if ref else []
    near = {"name": ref["name"], "kind": ref["kind"]} if ref and near_places else None

    if ask_ai is not None:
        try:
            if near:
                shown = near_places
                lines = [f"{catalog_line(p)}|{p['distance_km']}km" for p in shown]
                system = SYSTEM + f"[기준점] {near['name']} (아래는 여기서 가까운 순)\n" + "\n".join(lines)
            else:
                # 549곳을 모두 보내면 7만 자가 넘어 느리고 비쌉니다. 지역이 보이면 그 지역 가게만 보냅니다.
                area = chat_rule.said_area(messages)
                shown = [p for p in places if p["area"] == area] if area else places
                system = SYSTEM + "\n".join(catalog_line(p, brief=not area) for p in shown)
            answer = ask_ai(system, messages, REPLY_SCHEMA)
            reply = str(answer.get("reply", "")).strip()
            ids = answer.get("place_ids") or []
            chosen = keep_known(ids, {p["id"]: p for p in shown})
            # 번호를 줬는데 하나도 DB 에 없으면, 답 글에도 지어낸 가게가 들어 있을 수 있어 버립니다.
            if reply and (chosen or not ids):
                return {"mode": "ai", "reply": reply, "near": near, "places": chosen}
        except (GeminiError, AttributeError, TypeError) as error:
            # 아래 규칙 방식으로 넘어갑니다(방문객에게는 mode 가 rule 로 보임). 왜 넘어갔는지는 서버 로그에만 남깁니다.
            logger.warning("챗봇 AI 실패 → 규칙 방식: %s %s", type(error).__name__, error)

    picked = chat_rule.pick(messages, places, near_places if near else None, near["name"] if near else None)
    return {"mode": "rule", "near": near, **picked}
