"""가게 추천 챗봇 주소. 누구나 쓸 수 있습니다. 일은 services/chat 이 합니다."""

from fastapi import APIRouter, Depends, HTTPException

from deps import get_chat_ai
from repo import get_repo
from schemas import ChatReply, ChatRequest
from services.chat import PlacesUnavailable, chat

router = APIRouter(tags=["챗봇"])


@router.post("/chat", response_model=ChatReply)
def post_chat(body: ChatRequest, repo=Depends(get_repo), ask_ai=Depends(get_chat_ai)):
    if body.messages[-1].role != "user":
        raise HTTPException(status_code=422, detail="마지막 메시지는 방문객(user)의 말이어야 합니다.")
    try:
        location = body.location.model_dump() if body.location else None
        return chat([m.model_dump() for m in body.messages], repo, ask_ai, location)
    except PlacesUnavailable:
        raise HTTPException(status_code=503, detail="가게 목록을 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.")
