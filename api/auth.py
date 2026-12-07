"""로그인 확인.

화면(웹)이 구글 로그인으로 받은 토큰을 `Authorization: Bearer <토큰>` 으로 보내면,
서버가 Supabase 에 "이 토큰 주인이 누구냐"고 물어 사용자를 확인합니다.
화면이 보낸 사용자 ID 를 그대로 믿지 않는 것이 핵심입니다.
"""

import httpx
from fastapi import Depends, Header, HTTPException

from config import settings
from repo import get_repo
from schemas import User

# 연결은 한 번만 만들어 계속 씁니다. 부를 때마다 새로 만들면 매번 0.2초쯤 더 걸립니다.
_http = httpx.Client(timeout=5)


def verify_token(token: str) -> User | None:
    """Supabase 에 토큰을 확인받습니다. 틀리거나 만료됐으면 None."""
    if not settings.supabase_url or not token:
        return None
    try:
        response = _http.get(
            f"{settings.supabase_url}/auth/v1/user",
            headers={"apikey": settings.supabase_service_role_key, "Authorization": f"Bearer {token}"},
        )
    except httpx.HTTPError:
        return None
    if response.status_code != 200:
        return None
    data = response.json()
    if not data.get("id"):
        return None
    return User(id=data["id"], email=data.get("email"))


def get_current_user(authorization: str | None = Header(default=None), repo=Depends(get_repo)) -> User:
    """로그인이 필요한 주소에 붙이는 문지기. 로그인이 틀리면 401, 관리자가 이용 정지한 계정이면 403."""
    if not authorization or not authorization.lower().startswith("bearer "):
        raise HTTPException(status_code=401, detail="로그인이 필요합니다.")
    user = verify_token(authorization[7:].strip())
    if user is None:
        raise HTTPException(status_code=401, detail="로그인 정보가 올바르지 않거나 만료되었습니다.")
    # 토큰이 맞아도 정지된 계정이면 막습니다. (토큰 주인의 id 로만 확인 — 화면이 보낸 값은 안 믿음)
    if repo.get_suspension(user.id):
        raise HTTPException(status_code=403, detail="이용이 정지된 계정입니다.")
    return user


def get_admin_user(user: User = Depends(get_current_user)) -> User:
    """관리자 전용 주소의 문지기. 로그인(401) → 이메일이 ADMIN_EMAILS 에 있는지(403).
    이메일은 화면이 보낸 값이 아니라 Supabase 가 토큰으로 확인해 준 값입니다."""
    if not user.email or user.email.lower() not in settings.admin_emails:
        raise HTTPException(status_code=403, detail="관리자만 쓸 수 있어요.")
    return user
