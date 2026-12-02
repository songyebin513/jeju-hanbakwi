"""실제 가게 목록 주소: 목록(거르기·쪽 나눔), 한 곳. 누구나 볼 수 있습니다.

549곳이라 서버(repo.list_places)가 분류·지역·이름으로 거르고 쪽을 나눕니다.
"""

from fastapi import APIRouter, Depends, HTTPException, Query

from repo import get_repo
from schemas import AreaCountList, Place, PlaceList
from services.place_areas import area_counts

router = APIRouter(tags=["실제 가게"])


@router.get("/places", response_model=PlaceList)
def list_places(
    category: str | None = Query(None, description="소품샵 · 기념품샵 · 공방 · 전시"),
    area: str | None = Query(None, description="예: 제주시 애월읍"),
    q: str | None = Query(None, max_length=50, description="이름에 들어간 글자"),
    page: int = Query(1, ge=1),
    size: int = Query(50, ge=1, le=100),
    repo=Depends(get_repo),
):
    items, total = repo.list_places(category=category, area=area, q=q, page=page, size=size)
    return {"items": items, "total": total, "page": page, "size": size}


# /places/{place_id} 보다 먼저 둡니다. 뒤에 두면 "areas" 가 가게 번호로 읽힙니다.
@router.get("/places/areas", response_model=AreaCountList)
def list_place_areas(
    category: str | None = Query(None, description="소품샵 · 기념품샵 · 공방 · 전시"),
    q: str | None = Query(None, max_length=50, description="이름에 들어간 글자"),
    repo=Depends(get_repo),
):
    areas = repo.list_place_areas(category=category, q=q)
    return {"items": area_counts(areas), "total": len(areas)}


@router.get("/places/{place_id}", response_model=Place)
def get_place(place_id: str, repo=Depends(get_repo)):
    place = repo.get_place(place_id)
    if place is None:
        raise HTTPException(status_code=404, detail="가게를 찾을 수 없습니다.")
    return place
