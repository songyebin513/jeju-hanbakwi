"""관리자 전용 주소: 가게 목록·검색, 추가, 고침, 숨김, 사진 올리기·빼기, AI 변경안(제안 → 적용) / 사용자 목록·검색, 이용 정지·해제. (ADMIN_EMAILS 에 있는 이메일만)

Depends(get_admin_user) 가 로그인(401)과 관리자 여부(403)를 확인합니다. 일은 services/admin_places.py 가 합니다.
가게는 지우지 않고 숨기고, 사용자도 지우지 않고 이용 정지 · 해제만 합니다(둘 다 되돌릴 수 있음). 사용 기록 · 동의 기록은 건드리지 않습니다.
"""

from fastapi import APIRouter, Depends, HTTPException, Query

from auth import get_admin_user
from deps import get_chat_ai
from repo import get_repo
from schemas import (
    AdminPlace, AdminPlaceList, AdminUser, AdminUserList, AiApplyRequest, AiApplyResponse, AiProposal,
    AiProposeRequest, HiddenRequest, PhotoUpload, PlaceInput, SuspensionRequest, User,
)
from services import admin_ai, admin_photos, admin_places, admin_users

router = APIRouter(prefix="/admin", tags=["관리자"])


@router.get("/places", response_model=AdminPlaceList)
def admin_list_places(
    category: str | None = Query(None, description="소품샵 · 기념품샵 · 공방 · 전시"),
    area: str | None = Query(None, description="예: 제주시 애월읍"),
    q: str | None = Query(None, max_length=50, description="이름에 들어간 글자"),
    page: int = Query(1, ge=1),
    size: int = Query(20, ge=1, le=50),
    _admin: User = Depends(get_admin_user),
    repo=Depends(get_repo),
):
    # 관리자는 숨긴 가게도 봅니다(각 가게의 hidden 으로 구분)
    items, total = repo.list_places(category=category, area=area, q=q, page=page, size=size, include_hidden=True)
    return {"items": items, "total": total, "page": page, "size": size}


@router.post("/places", response_model=AdminPlace, status_code=201)
def admin_create_place(body: PlaceInput, _admin: User = Depends(get_admin_user), repo=Depends(get_repo)):
    try:
        return admin_places.create_place(repo, body)
    except admin_places.InvalidPlace as error:
        raise HTTPException(status_code=422, detail=str(error))


@router.put("/places/{place_id}", response_model=AdminPlace)
def admin_update_place(place_id: str, body: PlaceInput, _admin: User = Depends(get_admin_user), repo=Depends(get_repo)):
    try:
        return admin_places.update_place(repo, place_id, body)
    except admin_places.InvalidPlace as error:
        raise HTTPException(status_code=422, detail=str(error))
    except admin_places.NotFound:
        raise HTTPException(status_code=404, detail="가게를 찾을 수 없습니다.")


@router.put("/places/{place_id}/hidden", response_model=AdminPlace)
def admin_set_hidden(place_id: str, body: HiddenRequest, _admin: User = Depends(get_admin_user), repo=Depends(get_repo)):
    """가게는 지우지 않고 숨깁니다(hidden=true). 다시 보이게 하려면 false. 숨긴 가게는 공개 주소에서 빠집니다."""
    try:
        return admin_places.set_hidden(repo, place_id, body.hidden)
    except admin_places.NotFound:
        raise HTTPException(status_code=404, detail="가게를 찾을 수 없습니다.")


@router.put("/places/{place_id}/photo", response_model=AdminPlace)
def admin_upload_photo(place_id: str, body: PhotoUpload, _admin: User = Depends(get_admin_user), repo=Depends(get_repo)):
    """가게 제공 · 직접 촬영 사진만 올립니다. 전에 올린 사진은 바뀝니다."""
    try:
        return admin_photos.upload_photo(repo, place_id, body)
    except admin_photos.InvalidPhoto as error:
        raise HTTPException(status_code=422, detail=str(error))
    except admin_places.NotFound:
        raise HTTPException(status_code=404, detail="가게를 찾을 수 없습니다.")


@router.delete("/places/{place_id}/photo", response_model=AdminPlace)
def admin_remove_photo(place_id: str, _admin: User = Depends(get_admin_user), repo=Depends(get_repo)):
    """사진만 뺍니다(가게는 그대로)."""
    try:
        return admin_photos.remove_photo(repo, place_id)
    except admin_places.NotFound:
        raise HTTPException(status_code=404, detail="가게를 찾을 수 없습니다.")


@router.post("/ai/propose", response_model=AiProposal)
def admin_ai_propose(body: AiProposeRequest, _admin: User = Depends(get_admin_user), repo=Depends(get_repo), ask_ai=Depends(get_chat_ai)):
    """말로 시킨 일을 AI 가 "변경안"으로 만듭니다. DB 는 바뀌지 않습니다(적용은 /admin/ai/apply)."""
    try:
        return admin_ai.propose(repo, body.message, ask_ai)
    except admin_ai.AiUnavailable:
        raise HTTPException(status_code=503, detail="AI 가 지금 답하지 못해요. 잠시 뒤 다시 시도해 주세요.")


@router.post("/ai/apply", response_model=AiApplyResponse)
def admin_ai_apply(body: AiApplyRequest, _admin: User = Depends(get_admin_user), repo=Depends(get_repo)):
    """관리자가 고른 변경안을 하나씩 반영합니다. 안마다 성공 · 실패가 따로 돌아옵니다."""
    return {"results": admin_ai.apply(repo, body.actions)}


@router.get("/users", response_model=AdminUserList)
def admin_list_users(
    q: str | None = Query(None, max_length=50, description="이메일에 들어간 글자"),
    suspended_only: bool = Query(False, description="정지된 사용자만"),
    page: int = Query(1, ge=1),
    size: int = Query(20, ge=1, le=50),
    _admin: User = Depends(get_admin_user),
    repo=Depends(get_repo),
):
    items, total = admin_users.list_users(repo, q, suspended_only, page, size)
    return {"items": items, "total": total, "page": page, "size": size}


@router.put("/users/{user_id}/suspension", response_model=AdminUser)
def admin_set_suspension(user_id: str, body: SuspensionRequest, admin: User = Depends(get_admin_user), repo=Depends(get_repo)):
    """사용자를 지우지 않고 이용 정지(true) · 해제(false). 정지할 수 없는 대상(자신 · 다른 관리자)은 409."""
    try:
        return admin_users.set_suspension(repo, admin.id, user_id, body.suspended, body.reason)
    except admin_users.NotFound:
        raise HTTPException(status_code=404, detail="사용자를 찾을 수 없습니다.")
    except admin_users.NotAllowed as error:
        raise HTTPException(status_code=409, detail=str(error))
