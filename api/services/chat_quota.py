"""챗봇 사용량 지키기. (POST /chat 앞의 문지기)

Gemini 는 쓴 만큼 돈이 들고, 누가 주소를 마구 부르면 서버 키의 한도가 금방 바닥납니다. 그래서
1) 같은 사람이 1분에 5번 넘게 보내면 막고          → TooFast (429)
2) 서버 키로는 사람마다 3번까지만 AI 로 답하고      → FreeUsedUp (403)
3) 그 뒤에는 방문객 본인 키(X-Gemini-Key)로 묻습니다. 본인 키는 저장하지 않고 이번 요청에만 씁니다.
   본인 키가 틀렸으면                               → BadOwnKey (400)
사람은 로그인으로 확인한 user.id 로만 셉니다. (화면이 보낸 ID 는 믿지 않음)
"""

from collections.abc import Callable
from datetime import datetime, timedelta, timezone

from config import settings
from services.chat import chat
from services.gemini import GeminiError

FREE_CHATS = 3
PER_MINUTE = 5
MAX_KEY_LENGTH = 100  # Gemini 키는 39자. 이보다 훨씬 길면 키가 아닙니다.
# Gemini 가 키를 거절할 때 주는 상태 번호. (틀린 키는 400 API_KEY_INVALID)
BAD_KEY_STATUS = {400, 401, 403}


class TooFast(Exception):
    """1분에 PER_MINUTE 번을 넘김"""


class FreeUsedUp(Exception):
    """무료 횟수를 다 썼는데 본인 키가 없음"""


class BadOwnKey(Exception):
    """본인 키가 틀렸거나 너무 김"""


def free_left(repo, user_id: str) -> int:
    used = repo.count_chat_usage(user_id, free_only=True)
    return max(0, FREE_CHATS - used)


def _with_own_key(ask_ai: Callable, own_key: str) -> Callable:
    """본인 키로 묻는 함수. 키가 틀렸을 때만 BadOwnKey 로 바꿉니다.
    BadOwnKey 는 GeminiError 가 아니어서, 챗봇이 조용히 규칙 방식으로 넘어가지 않고 방문객에게 알릴 수 있습니다."""

    def ask(system, messages, schema):
        try:
            return ask_ai(system, messages, schema, api_key=own_key)
        except GeminiError as error:
            if error.status in BAD_KEY_STATUS:
                raise BadOwnKey() from error
            raise

    return ask


def chat_with_quota(user_id: str, own_key: str | None, messages: list[dict], repo,
                    ask_ai: Callable, location: dict | None = None) -> dict:
    """제한을 확인하고 챗봇에 묻습니다 → chat() 의 답 + free_left"""
    since = (datetime.now(timezone.utc) - timedelta(minutes=1)).isoformat()
    if repo.count_chat_usage(user_id, since=since) >= PER_MINUTE:
        raise TooFast()

    own_key = (own_key or "").strip()
    if len(own_key) > MAX_KEY_LENGTH:
        raise BadOwnKey()

    left = free_left(repo, user_id)
    use_server_key = False
    if own_key:
        ask = _with_own_key(ask_ai, own_key)
    elif not settings.gemini_api_key:
        ask = None  # 서버에 AI 키가 없으면 규칙 방식으로만 답하고 무료 횟수는 세지 않습니다.
    elif left > 0:
        ask, use_server_key = ask_ai, True
    else:
        raise FreeUsedUp()

    free = False
    try:
        result = chat(messages, repo, ask, location)
        # AI 가 붐벼 규칙 방식으로 답했으면 무료 횟수를 줄이지 않습니다. (방문객 탓이 아니므로)
        free = use_server_key and result["mode"] == "ai"
    finally:
        # 실패한 번도 적어야 1분 제한을 피해 가지 못합니다.
        # 두 요청이 동시에 오면 3번을 살짝 넘길 수 있지만, 교재에서는 단순함을 택했습니다.
        repo.add_chat_usage(user_id, free)
    return {**result, "free_left": left - 1 if free else left}
