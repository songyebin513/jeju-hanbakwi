"""좌표로 거리를 재고 가까운 가게를 고르는 계산. (DB · 바깥 서비스를 부르지 않는 순수 함수)

가게 좌표는 research/fetch_place_coords.py 가 브이월드로 한 번 받아 DB 에 넣어 둔 값입니다.
거리는 지구를 공으로 본 직선 거리(하버사인)입니다. 걷거나 차로 가는 길의 거리와 다릅니다.
"""

import math

EARTH_KM = 6371.0
# 제주도를 감싸는 네모. 방문객 위치가 이 밖이면 "근처" 기준으로 쓰지 않습니다.
JEJU_LAT = (33.10, 33.60)
JEJU_LNG = (126.10, 127.00)


def distance_km(lat1: float, lng1: float, lat2: float, lng2: float) -> float:
    """두 점 사이 직선 거리(km)."""
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp, dl = p2 - p1, math.radians(lng2 - lng1)
    a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * EARTH_KM * math.asin(math.sqrt(a))


def in_jeju(lat: float, lng: float) -> bool:
    return JEJU_LAT[0] < lat < JEJU_LAT[1] and JEJU_LNG[0] < lng < JEJU_LNG[1]


def nearby(places: list[dict], lat: float, lng: float, radius_km: float, limit: int,
           exclude: str | None = None, category: str | None = None) -> tuple[list[dict], int]:
    """기준점에서 radius_km 안의 가게를 가까운 순으로 → (최대 limit 곳, 반경 안 전체 수).
    돌려주는 가게에는 distance_km(소수 첫째 자리)가 붙습니다. 좌표가 없는 가게는 빠집니다."""
    found = []
    for place in places:
        if place.get("lat") is None or place.get("lng") is None:
            continue
        if place["id"] == exclude or (category and place["category"] != category):
            continue
        km = distance_km(lat, lng, place["lat"], place["lng"])
        if km <= radius_km:
            found.append((km, place["name"], place))
    found.sort(key=lambda f: (f[0], f[1]))  # 거리가 같으면(같은 건물) 이름 순
    items = [{**place, "distance_km": round(km, 1)} for km, _, place in found[:limit]]
    return items, len(found)
