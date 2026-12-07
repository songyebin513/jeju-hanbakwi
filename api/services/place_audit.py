"""가게 일괄 정리용 점검. 어떤 가게가 문제인지는 AI 가 아니라 여기서 규칙으로 찾습니다.

관리자 AI(services/admin_ai.py)는 "어떤 점검인지"(audit)만 고르고, 이 파일이 가게 목록을 훑어 update · hide 안으로 풀어 줍니다.
그래서 AI 가 없는 가게를 지어내도 여기까지 오지 못합니다. 안은 admin_ai 가 한 번 더 값 검사를 거칩니다.
지역 · 종류 규칙은 research/build_places.py 의 area_of · GROUP 과 같습니다(DB 에 넣을 때 쓴 규칙으로 틀린 곳을 가려냅니다).
"""

import re

from schemas import AiAction, AiFields
from services.place_areas import PLACE_AREAS

AUDITS = ("duplicates", "area", "category", "missing")
AUDIT_LABELS = {"duplicates": "중복 가게", "area": "지역이 주소와 다른 가게", "category": "종류가 업종과 다른 가게", "missing": "주소나 좌표가 빠진 가게"}

# 카카오맵 업종 → 우리 분류 4가지 (research/build_places.py 의 GROUP 과 같은 표)
GROUP = {}
for _c in ["인테리어장식판매", "디자인문구", "문구,사무용품", "생활용품점", "패션잡화점", "액세서리", "골동품", "의류소품", "주방용품"]:
    GROUP[_c] = "소품샵"
GROUP["기념품판매"] = "기념품샵"
for _c in ["미술,공예", "도자기", "도자기,도예촌", "목공예", "가죽공예", "수예,자수", "전통공예", "향수", "보석,귀금속", "액자,표구"]:
    GROUP[_c] = "공방"
for _c in ["미술관", "전시관", "화랑", "문화시설"]:
    GROUP[_c] = "전시"

PREFIX = "제주특별자치도 "


def area_of(address: str) -> str | None:
    """주소에서 읍·면을 뽑습니다. 읍·면이 아니면 '제주시 시내' 처럼. 주소가 비었거나 제주시 · 서귀포시가 아니면 None."""
    text = address.removeprefix(PREFIX).strip()
    m = re.match(r"(제주시|서귀포시) (\S+[읍면])(?=\s|$)", text)
    if m:
        return f"{m.group(1)} {m.group(2)}"
    head = text.split()[0] if text else ""
    return f"{head} 시내" if head in ("제주시", "서귀포시") else None


def _norm(name: str) -> str:
    return re.sub(r"[\s\-·().,_/]+", "", name).lower()


def _richness(place: dict) -> tuple:
    """같은 가게가 둘일 때 남길 쪽을 고르는 점수: 소개 · 사진 · 카카오 번호(직접 추가 아님) · 좌표가 많은 쪽."""
    return (
        bool(place.get("details")),
        bool(place.get("photo")),
        not str(place["id"]).startswith("manual-"),
        place.get("lat") is not None,
    )


def _hide(place: dict, summary: str, warning: str | None = None) -> AiAction:
    return AiAction(op="hide", place_id=place["id"], place_name=place["name"], summary=summary, warning=warning)


def _update(place: dict, summary: str, fields: AiFields) -> AiAction:
    return AiAction(op="update", place_id=place["id"], place_name=place["name"], summary=summary, fields=fields)


def _duplicates(places: list[dict]) -> list[AiAction]:
    groups: dict[tuple, list[dict]] = {}
    for place in places:
        if place.get("hidden"):
            continue
        key = (_norm(place["name"]), place["area"])
        if key[0]:
            groups.setdefault(key, []).append(place)
    actions = []
    for group in groups.values():
        if len(group) < 2:
            continue
        keep = max(group, key=lambda p: (_richness(p), p["id"]))
        for place in group:
            if place is not keep:
                actions.append(_hide(place, f"'{place['name']}' ({place['area']}) 중복 — {keep['id']} 번 가게를 남기고 숨겨요", "같은 이름 · 같은 지역이라고 규칙으로 찾은 것이에요. 다른 가게일 수도 있으니 확인해 주세요."))
    return actions


def _areas(places: list[dict]) -> list[AiAction]:
    actions = []
    for place in places:
        expected = area_of(place.get("address") or "")
        if expected and expected in PLACE_AREAS and expected != place["area"]:
            actions.append(_update(place, f"주소로 보면 지역이 '{place['area']}' 가 아니라 '{expected}'", AiFields(area=expected)))
    return actions


def _categories(places: list[dict]) -> list[AiAction]:
    actions = []
    for place in places:
        expected = GROUP.get(place.get("kakao_category") or "")
        if expected and expected != place["category"]:
            actions.append(_update(place, f"카카오 업종 '{place['kakao_category']}' 으로는 종류가 '{place['category']}' 가 아니라 '{expected}'", AiFields(category=expected)))
    return actions


def _missing(places: list[dict]) -> list[str]:
    return [p["name"] for p in places if not p.get("hidden") and (not (p.get("address") or "").strip() or p.get("lat") is None or p.get("lng") is None)]


def run(audit: str, places: list[dict]) -> dict:
    """점검 하나 → {"actions": [AiAction…](전부), "note": 관리자에게 보여 줄 한마디}. audit 이 모르는 값이면 ValueError."""
    if audit == "missing":
        names = _missing(places)
        shown = ", ".join(names[:10]) + (f" 외 {len(names) - 10}곳" if len(names) > 10 else "")
        note = f"{AUDIT_LABELS[audit]}: {len(names)}곳" + (f" ({shown}). 값은 제가 모르니 '고치기'에서 넣어 주세요." if names else " — 없어요.")
        return {"actions": [], "note": note}
    finder = {"duplicates": _duplicates, "area": _areas, "category": _categories}.get(audit)
    if finder is None:
        raise ValueError(audit)
    actions = finder(places)
    note = f"{AUDIT_LABELS[audit]}: {len(actions)}곳" if actions else f"{AUDIT_LABELS[audit]}: 찾지 못했어요. 깔끔해요."
    return {"actions": actions, "note": note}
