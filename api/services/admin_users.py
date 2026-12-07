"""관리자의 사용자 이용 정지 · 해제. (routers/admin.py 가 부르고, DB 는 repo 가 만집니다)

사용자를 지우지 않습니다. 정지하면 user_suspensions 에 한 줄이 생기고(auth.get_current_user 가 막음), 해제하면 그 줄만 지웁니다.
관리자 자신과 다른 관리자(ADMIN_EMAILS)는 정지할 수 없습니다. (관리자가 스스로 잠기면 풀 사람이 없어지므로)
"""

from config import settings


class NotFound(Exception):
    """그 id 의 사용자가 없음"""


class NotAllowed(Exception):
    """정지할 수 없는 대상 (message 를 화면에 그대로 보여 줍니다)"""


def _merge(user: dict, suspensions: dict) -> dict:
    row = suspensions.get(user["id"])
    return {
        **user,
        "suspended": row is not None,
        "suspended_at": row["suspended_at"] if row else None,
        "reason": row["reason"] if row else "",
    }


def list_users(repo, q: str | None, suspended_only: bool, page: int, size: int):
    """이메일에 q 가 들어간 사용자를 가입이 늦은 순으로. → (이번 쪽 목록, 전체 수). 사용자가 많지 않아 서버에서 거르고 자릅니다."""
    suspensions = repo.list_suspensions()
    users = [_merge(u, suspensions) for u in repo.list_auth_users()]
    word = (q or "").strip().lower()
    if word:
        users = [u for u in users if word in (u["email"] or "").lower()]
    if suspended_only:
        users = [u for u in users if u["suspended"]]
    users.sort(key=lambda u: u["created_at"] or "", reverse=True)
    start = (page - 1) * size
    return users[start : start + size], len(users)


def set_suspension(repo, admin_id: str, user_id: str, suspended: bool, reason: str) -> dict:
    user = repo.get_auth_user(user_id)
    if user is None:
        raise NotFound()
    if suspended:
        if user_id == admin_id:
            raise NotAllowed("자기 자신은 정지할 수 없어요.")
        if (user["email"] or "").lower() in settings.admin_emails:
            raise NotAllowed("관리자는 정지할 수 없어요.")
        repo.suspend_user(user_id, reason.strip())
    else:
        repo.unsuspend_user(user_id)
    return _merge(user, repo.list_suspensions())
