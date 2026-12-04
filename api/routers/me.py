"""로그인한 사람만 쓰는 주소: 내 정보, 개인정보 동의.

get_current_user 가 토큰을 확인해 준 사용자만 씁니다.
화면이 보낸 사용자 ID 는 받지 않습니다. (남의 ID 를 적어 보내면 남의 것을 볼 수 있게 되므로)
"""

from fastapi import APIRouter, Depends, HTTPException, Response

from auth import get_current_user
from repo import get_repo
from schemas import Consent, ConsentRequest, User
from services import account, consent

router = APIRouter(prefix="/me", tags=["내 정보"])


@router.get("", response_model=User)
def me(user: User = Depends(get_current_user)):
    return user


@router.get("/consent", response_model=Consent)
def get_my_consent(user: User = Depends(get_current_user), repo=Depends(get_repo)):
    return consent.get_consent(repo, user.id)


@router.put("/consent", response_model=Consent)
def put_my_consent(body: ConsentRequest, user: User = Depends(get_current_user), repo=Depends(get_repo)):
    try:
        return consent.save_consent(repo, user.id, body.version, body.marketing)
    except consent.VersionMismatch:
        raise HTTPException(status_code=409, detail="개인정보 문서가 새로 바뀌었어요. 화면을 새로 고친 뒤 다시 동의해 주세요.")


@router.delete("", status_code=204)
def delete_me(user: User = Depends(get_current_user), repo=Depends(get_repo)):
    """계정 삭제. 토큰의 주인만 지울 수 있고, 되돌릴 수 없습니다."""
    try:
        account.delete_account(repo, user.id)
    except account.DeleteFailed:
        raise HTTPException(status_code=503, detail="계정을 지우지 못했어요. 잠시 뒤 다시 시도해 주세요.")
    return Response(status_code=204)
