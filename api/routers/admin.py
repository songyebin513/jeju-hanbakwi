"""관리자 전용 주소: 가게 목록·검색, 추가, 고침, 삭제. (ADMIN_EMAILS 에 있는 이메일만)

Depends(get_admin_user) 가 로그인(401)과 관리자 여부(403)를 확인합니다. 일은 services/admin_places.py 가 합니다.
관리자가 고치는 것은 가게(places)의 이름 · 분류 · 지역 · 주소 · 좌표 · 분위기 요약뿐입니다. 사용자 기록은 건드리지 않습니다.
"""

from fastapi import APIRouter, Depends, HTTPException, Query, Response

from auth import get_admin_user
from repo import get_repo
from schemas import Place, PlaceInput, PlaceList, User
from services import admin_places

router = APIRouter(prefix="/admin", tags=["관리자"])


@router.get("/places", response_model=PlaceList)
def admin_list_places(
    category: str | None = Query(None, description="소품샵 · 기념품샵 · 공방 · 전시"),
    area: str | None = Query(None, description="예: 제주시 애월읍"),
    q: str | None = Query(None, max_length=50, description="이름에 들어간 글자"),
    page: int = Query(1, ge=1),
    size: int = Query(20, ge=1, le=100),
    _admin: User = Depends(get_admin_user),
    repo=Depends(get_repo),
):
    items, total = repo.list_places(category=category, area=area, q=q, page=page, size=size)
    return {"items": items, "total": total, "page": page, "size": size}


@router.post("/places", response_model=Place, status_code=201)
def admin_create_place(body: PlaceInput, _admin: User = Depends(get_admin_user), repo=Depends(get_repo)):
    try:
        return admin_places.create_place(repo, body)
    except admin_places.InvalidPlace as error:
        raise HTTPException(status_code=422, detail=str(error))


@router.put("/places/{place_id}", response_model=Place)
def admin_update_place(place_id: str, body: PlaceInput, _admin: User = Depends(get_admin_user), repo=Depends(get_repo)):
    try:
        return admin_places.update_place(repo, place_id, body)
    except admin_places.InvalidPlace as error:
        raise HTTPException(status_code=422, detail=str(error))
    except admin_places.NotFound:
        raise HTTPException(status_code=404, detail="가게를 찾을 수 없습니다.")


@router.delete("/places/{place_id}", status_code=204)
def admin_delete_place(place_id: str, _admin: User = Depends(get_admin_user), repo=Depends(get_repo)):
    try:
        admin_places.delete_place(repo, place_id)
    except admin_places.NotFound:
        raise HTTPException(status_code=404, detail="가게를 찾을 수 없습니다.")
    return Response(status_code=204)
