"""실제 가게 목록 주소: 목록(거르기·커서 방식), 한 곳. 누구나 볼 수 있습니다.

549곳이라 서버(repo.page_places)가 분류·지역·이름으로 거르고 커서 방식으로 나눠 줍니다.
"""

from fastapi import APIRouter, Depends, HTTPException, Query

from repo import get_repo
from schemas import AreaCountList, NearbyList, Place, PlaceList
from services import pagination
from services.cursor import InvalidCursor
from services.pagination import BAD_CURSOR
from services.geo import nearby
from services.place_areas import area_counts

router = APIRouter(tags=["실제 가게"])


@router.get("/places", response_model=PlaceList)
def list_places(
    category: str | None = Query(None, description="소품샵 · 기념품샵 · 공방 · 전시"),
    area: str | None = Query(None, description="예: 제주시 애월읍"),
    q: str | None = Query(None, max_length=50, description="이름에 들어간 글자"),
    cursor: str | None = Query(None, max_length=300, description="앞 응답의 next_cursor. 처음엔 보내지 않음"),
    size: int = Query(50, ge=1, le=50),
    repo=Depends(get_repo),
):
    try:
        return pagination.places_page(repo, category, area, q, size, cursor)
    except InvalidCursor:
        raise HTTPException(status_code=400, detail=BAD_CURSOR)


# /places/{place_id} 보다 먼저 둡니다. 뒤에 두면 "areas" 가 가게 번호로 읽힙니다.
@router.get("/places/areas", response_model=AreaCountList)
def list_place_areas(
    category: str | None = Query(None, description="소품샵 · 기념품샵 · 공방 · 전시"),
    q: str | None = Query(None, max_length=50, description="이름에 들어간 글자"),
    repo=Depends(get_repo),
):
    areas = repo.list_place_areas(category=category, q=q)
    return {"items": area_counts(areas), "total": len(areas)}


# 이것도 /places/{place_id} 보다 먼저 둡니다.
@router.get("/places/nearby", response_model=NearbyList)
def list_nearby_places(
    lat: float = Query(ge=-90, le=90, description="기준점 위도"),
    lng: float = Query(ge=-180, le=180, description="기준점 경도"),
    exclude: str | None = Query(None, description="뺄 가게 id (기준이 된 가게 자신)"),
    category: str | None = Query(None, description="소품샵 · 기념품샵 · 공방 · 전시"),
    radius_km: float = Query(5, ge=0.1, le=30),
    limit: int = Query(5, ge=1, le=20),
    repo=Depends(get_repo),
):
    places, _ = repo.list_places(page=1, size=1000)  # 549곳이라 모두 읽어 거리를 잽니다
    items, total = nearby(places, lat, lng, radius_km, limit, exclude=exclude, category=category)
    return {"items": items, "total": total}


@router.get("/places/{place_id}", response_model=Place)
def get_place(place_id: str, repo=Depends(get_repo)):
    place = repo.get_place(place_id)
    if place is None:
        raise HTTPException(status_code=404, detail="가게를 찾을 수 없습니다.")
    return place
