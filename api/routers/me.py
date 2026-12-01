"""로그인한 사람만 쓰는 주소: 내 정보.

get_current_user 가 토큰을 확인해 준 사용자만 씁니다.
화면이 보낸 사용자 ID 는 받지 않습니다. (남의 ID 를 적어 보내면 남의 것을 볼 수 있게 되므로)
"""

from fastapi import APIRouter, Depends

from auth import get_current_user
from schemas import User

router = APIRouter(prefix="/me", tags=["내 정보"])


@router.get("", response_model=User)
def me(user: User = Depends(get_current_user)):
    return user
