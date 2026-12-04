"""가게 추천 챗봇 주소. 로그인한 사람만 씁니다. 사용량 확인은 services/chat_quota, 추천은 services/chat 이 합니다."""

from fastapi import APIRouter, Depends, Header, HTTPException

from auth import get_current_user
from deps import get_chat_ai
from repo import get_repo
from schemas import ChatQuota, ChatReply, ChatRequest, User
from services import chat_quota, consent
from services.chat import PlacesUnavailable

router = APIRouter(tags=["챗봇"])


def require_consent(user: User = Depends(get_current_user), repo=Depends(get_repo)) -> User:
    """챗봇은 개인정보 수집·이용에 동의한 사람만 씁니다. (화면이 막아도 서버가 한 번 더 확인)"""
    if not consent.has_consented(repo, user.id):
        raise HTTPException(status_code=403, detail="개인정보 수집·이용에 동의해야 챗봇을 쓸 수 있어요.")
    return user


@router.get("/chat/quota", response_model=ChatQuota)
def get_quota(user: User = Depends(require_consent), repo=Depends(get_repo)):
    return {"free_limit": chat_quota.FREE_CHATS, "free_left": chat_quota.free_left(repo, user.id)}


@router.post("/chat", response_model=ChatReply)
def post_chat(
    body: ChatRequest,
    user: User = Depends(require_consent),
    repo=Depends(get_repo),
    ask_ai=Depends(get_chat_ai),
    # 방문객 본인 Gemini 키(선택). 저장하지 않고 이번 요청에만 씁니다.
    x_gemini_key: str | None = Header(default=None),
):
    if body.messages[-1].role != "user":
        raise HTTPException(status_code=422, detail="마지막 메시지는 방문객(user)의 말이어야 합니다.")
    try:
        location = body.location.model_dump() if body.location else None
        messages = [m.model_dump() for m in body.messages]
        return chat_quota.chat_with_quota(user.id, x_gemini_key, messages, repo, ask_ai, location)
    except chat_quota.TooFast:
        raise HTTPException(status_code=429, detail="너무 자주 보냈어요. 1분 뒤에 다시 시도해 주세요.")
    except chat_quota.FreeUsedUp:
        raise HTTPException(
            status_code=403, detail="무료 3번을 모두 썼어요. 본인 Gemini API 키를 넣으면 계속 쓸 수 있어요."
        )
    except chat_quota.BadOwnKey:
        raise HTTPException(status_code=400, detail="Gemini API 키가 올바르지 않아요. 키를 다시 확인해 주세요.")
    except PlacesUnavailable:
        raise HTTPException(status_code=503, detail="가게 목록을 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.")
