"""첫 화면 지역 지도에 쓰는 '지역(읍·면)별 가게 수' 계산. (DB 는 repo 가, 세기는 여기서)

지역은 docs/api.md 의 Place.area 13가지입니다. 가게가 0곳인 지역도 지도에 그려야 해서 모두 돌려줍니다.
"""

from collections import Counter

# 지도 · 칩과 같은 순서 (docs/api.md, web/src/lib/places.ts 의 PLACE_AREAS)
PLACE_AREAS = [
    "제주시 시내",
    "제주시 애월읍",
    "제주시 한림읍",
    "제주시 한경면",
    "제주시 조천읍",
    "제주시 구좌읍",
    "제주시 우도면",
    "서귀포시 시내",
    "서귀포시 대정읍",
    "서귀포시 안덕면",
    "서귀포시 남원읍",
    "서귀포시 표선면",
    "서귀포시 성산읍",
]


def area_counts(areas: list[str]) -> list[dict]:
    """가게마다의 area 목록 → [{"area", "count"}] 13개 (0곳 포함). 목록에 없는 지역 이름은 뒤에 붙입니다."""
    counted = Counter(areas)
    known = [{"area": area, "count": counted.get(area, 0)} for area in PLACE_AREAS]
    extra = [{"area": area, "count": n} for area, n in sorted(counted.items()) if area not in PLACE_AREAS]
    return known + extra
