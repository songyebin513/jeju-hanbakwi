"""챗봇의 규칙 방식: AI 키가 없거나 AI 가 실패했을 때 낱말 맞추기로 가게를 고릅니다.

"만들고 싶어요" → 공방, "애월" · "협재" → 제주시 애월읍 · 한림읍 처럼 표(아래 사전)로만 판단합니다.
판단이 틀린 낱말이 있으면 규칙을 복잡하게 만들지 말고 표에 한 줄 더합니다.
"""

import re

# 하고 싶은 일 → 가게 종류. "사고 싶다"는 소품샵 · 기념품샵 둘 다입니다.
CATEGORY_WORDS = {
    "소품샵": ["소품", "인테리어", "엽서", "굿즈", "문구", "사고", "살래", "사고싶", "쇼핑"],
    "기념품샵": ["기념품", "선물", "특산", "사고", "살래", "사고싶", "쇼핑"],
    "공방": ["만들", "만드", "체험", "공방", "원데이", "클래스", "향수", "도자기", "캔들", "반지"],
    # "보고 싶다"는 "만들어 보고 싶다"에도 들어가 넣지 않습니다.
    "전시": ["전시", "미술", "갤러리", "작품", "그림", "보러", "구경", "관람"],
}

# 낱말 → 지역(읍·면). 위에서부터 찾으므로 "서귀포" · "시내" 같은 넓은 낱말은 맨 아래에 둡니다.
AREA_WORDS = [
    ("제주시 애월읍", ["애월", "곽지", "한담", "새별오름"]),
    ("제주시 한림읍", ["한림", "협재", "금능", "비양도"]),
    ("제주시 한경면", ["한경", "신창", "고산", "저지", "수월봉"]),
    ("제주시 조천읍", ["조천", "함덕", "선흘", "북촌"]),
    ("제주시 구좌읍", ["구좌", "월정", "세화", "종달", "김녕", "평대", "비자림"]),
    ("제주시 우도면", ["우도"]),
    ("서귀포시 대정읍", ["대정", "모슬포", "가파도", "마라도"]),
    ("서귀포시 안덕면", ["안덕", "산방산", "사계", "화순", "오설록"]),
    ("서귀포시 남원읍", ["남원", "위미", "사려니"]),
    ("서귀포시 표선면", ["표선", "성읍", "가시리"]),
    ("서귀포시 성산읍", ["성산", "섭지코지", "광치기", "일출봉"]),
    ("서귀포시 시내", ["중문", "올레시장", "이중섭", "쇠소깍", "천지연", "서귀포"]),
    ("제주시 시내", ["제주시내", "공항", "동문", "탑동", "노형", "연동", "도두", "시내"]),
]

# 분위기 낱말로 쓰기에는 너무 흔한 말 (가게 소개 글 어디에나 들어감)
STOPWORDS = {"제주", "추천", "어디", "가게", "곳이", "근처", "주변", "있는", "싶어", "싶어요", "좋은", "해줘", "알려"}
MAX_PLACES = 5


def find_categories(text: str) -> list[str]:
    return [category for category, words in CATEGORY_WORDS.items() if any(w in text for w in words)]


def find_area(text: str) -> str | None:
    return next((area for area, words in AREA_WORDS if any(w in text for w in words)), None)


def said_area(messages: list[dict]) -> str | None:
    """방문객이 말한 지역. 마지막 말을 먼저 보고, 없으면 앞선 말에서 이어받습니다."""
    said = [m["text"] for m in messages if m["role"] == "user"]
    return find_area(said[-1]) or find_area(" ".join(said[:-1]))


def mood_words(text: str) -> list[str]:
    """두 글자 이상 한글 낱말. 조사가 붙어 있어도 앞 두세 글자로 소개 글과 맞춰 봅니다."""
    words = {w[:3] if len(w) > 3 else w for w in re.findall(r"[가-힣]{2,}", text)}
    return sorted(w for w in words if w not in STOPWORDS and len(w) >= 2)


def _place_text(place: dict) -> str:
    details = place.get("details") or {}
    items = " ".join(item.get("name", "") for item in details.get("items", []))
    return " ".join([place["name"], details.get("one_liner", ""), details.get("atmosphere", ""), items])


def pick(messages: list[dict], places: list[dict], near_places: list[dict] | None = None,
         near_name: str | None = None) -> dict:
    """대화와 전체 가게 → {"reply", "places"}. 마지막 말에 없는 지역 · 종류는 앞선 말에서 이어받습니다.
    near_places: 기준점에서 가까운 순으로 거리가 붙은 가게(chat.py 가 계산). 있으면 지역 대신 이것으로 고릅니다."""
    said = [m["text"] for m in messages if m["role"] == "user"]
    last, earlier = said[-1], " ".join(said[:-1])
    categories = find_categories(last) or find_categories(earlier)
    words = mood_words(last)
    if near_places is not None:
        return _pick_near(near_places, near_name or "기준점", categories, words)
    area = said_area(messages)

    candidates = [p for p in places if (not area or p["area"] == area) and (not categories or p["category"] in categories)]
    scored = []
    for place in candidates:
        text = _place_text(place)
        hits = sum(1 for w in words if w in text)
        # 소개 글이 있는 가게를 앞에 둡니다(방문객이 분위기를 미리 볼 수 있음).
        scored.append((hits * 2 + (1 if place.get("details") else 0), place["name"], place))
    scored.sort(key=lambda s: (-s[0], s[1]))
    chosen = [s[2] for s in scored[:MAX_PLACES]]

    if not area and not categories and not any(s[0] >= 2 for s in scored):
        return {
            "reply": "어떤 걸 찾으세요? 사고 싶은 물건(소품 · 기념품), 만들어 보고 싶은 것(공방 체험), "
            "보고 싶은 전시, 또는 가려는 곳(예: 애월, 성산)을 알려 주시면 그 근처 가게를 골라 드릴게요.",
            "places": [],
        }
    if not chosen:
        return {"reply": f"{area or '제주'}에서는 말씀하신 조건에 맞는 가게를 찾지 못했어요. 종류나 지역을 바꿔 물어봐 주세요.", "places": []}

    kind = " · ".join(categories) if categories else "가게"
    reply = f"{area or '제주'}의 {kind} {len(chosen)}곳을 골라 봤어요. 카드를 누르면 분위기와 파는 것을 볼 수 있어요."
    return {"reply": reply, "places": chosen}


def _pick_near(near_places: list[dict], near_name: str, categories: list[str], words: list[str]) -> dict:
    """기준점 근처에서: 종류가 맞는 가게 중 분위기 낱말이 맞는 곳 → 가까운 곳 순."""
    candidates = [p for p in near_places if not categories or p["category"] in categories]
    scored = sorted(candidates, key=lambda p: (-sum(1 for w in words if w in _place_text(p)), p["distance_km"]))
    chosen = scored[:MAX_PLACES]
    where = "지금 계신 곳" if near_name == "내 위치" else near_name
    if not chosen:
        return {"reply": f"{where} 근처에서는 말씀하신 조건에 맞는 가게를 찾지 못했어요. 종류를 바꿔 물어봐 주세요.", "places": []}
    kind = " · ".join(categories) if categories else "가게"
    reply = (f"{where}에서 가까운 {kind} {len(chosen)}곳을 골라 봤어요. "
             f"가장 가까운 곳은 {chosen[0]['name']}(약 {chosen[0]['distance_km']}km, 직선 거리)이에요.")
    return {"reply": reply, "places": chosen}
