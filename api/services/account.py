"""계정 삭제. (DELETE /me)

스토어(애플 5.1.1(v) · 구글 플레이)가 앱 안에서 계정을 지울 수 있게 하라고 요구합니다.
로그인 서비스에서 사용자를 지우면 사용 기록 · 동의 기록 · 찜 · 일정이 cascade 로 함께 지워집니다(supabase/migrations).
"""

import logging

log = logging.getLogger(__name__)


class DeleteFailed(Exception):
    """로그인 서비스가 사용자를 지우지 못함"""


def delete_account(repo, user_id: str) -> None:
    try:
        repo.delete_user(user_id)
    except Exception as error:  # Supabase 오류 종류가 여럿이라 한곳에서 묶어 처리
        log.exception("계정 삭제 실패")
        raise DeleteFailed() from error
