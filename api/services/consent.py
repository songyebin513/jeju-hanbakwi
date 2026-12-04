"""개인정보 동의: 지금 문서 버전과 동의 확인·저장. (GET · PUT /me/consent, 챗봇 문지기)

문서(처리방침 · 동의서)를 고쳐 다시 동의를 받아야 할 때 CONSENT_VERSION 을 올립니다.
웹 · 앱도 같은 값을 들고 있고(web/src/lib/legal.ts, app/lib/legal.dart), 다르면 저장을 거절해
"화면이 보여 준 문서"와 "기록된 버전"이 어긋나지 않게 합니다.
"""

from datetime import datetime, timezone

CONSENT_VERSION = "2026-12-04.2"


class VersionMismatch(Exception):
    """화면이 보낸 문서 버전이 서버의 현재 버전과 다름"""


def get_consent(repo, user_id: str) -> dict:
    """현재 버전에 대한 이 사람의 동의 상태. 동의한 적 없으면 agreed=False."""
    row = repo.get_consent(user_id, CONSENT_VERSION)
    return {
        "version": CONSENT_VERSION,
        "agreed": row is not None and bool(row["privacy"]),
        "marketing": bool(row["marketing"]) if row else False,
        "agreed_at": row["agreed_at"] if row else None,
    }


def has_consented(repo, user_id: str) -> bool:
    return get_consent(repo, user_id)["agreed"]


def save_consent(repo, user_id: str, version: str, marketing: bool) -> dict:
    """필수 동의(privacy)는 항상 true 로 저장합니다. 동의 안 한 사람은 이 함수를 부르지 않습니다."""
    if version != CONSENT_VERSION:
        raise VersionMismatch()
    existing = repo.get_consent(user_id, CONSENT_VERSION)
    # 다시 저장해도 처음 동의한 시각은 그대로 둡니다. (선택 동의만 바꿀 수 있게)
    agreed_at = existing["agreed_at"] if existing else datetime.now(timezone.utc).isoformat()
    repo.upsert_consent(user_id, CONSENT_VERSION, marketing, agreed_at)
    return get_consent(repo, user_id)
