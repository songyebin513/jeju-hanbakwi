"""환경변수(.env)를 한 곳에서 읽습니다.

비밀 값은 코드에 적지 않고 api/.env 파일에 둡니다. (.env 는 git 에 올라가지 않습니다)
처음에는 .env.example 을 .env 로 복사해서 값을 채우세요.
"""

import os
from pathlib import Path

from dotenv import load_dotenv

# 어디서 실행하든 api/.env 를 읽도록 이 파일 위치를 기준으로 찾습니다.
load_dotenv(Path(__file__).parent / ".env")


def _env(name: str, default: str = "") -> str:
    return os.getenv(name, default).strip()


def localhost_origin_regex(on_vercel: bool) -> str | None:
    """개발 중에는 localhost 의 어떤 포트든 허락합니다(Flutter 웹은 켤 때마다 포트가 바뀝니다).
    배포(Vercel)에서는 끕니다. 왜: 사용자 PC 에서 도는 아무 프로그램의 페이지나 이 서버를 부를 수 있게 되기 때문입니다."""
    return None if on_vercel else r"http://(localhost|127\.0\.0\.1)(:\d+)?"


class Settings:
    # Supabase (DB)
    supabase_url = _env("SUPABASE_URL").rstrip("/")
    supabase_service_role_key = _env("SUPABASE_SERVICE_ROLE_KEY")

    # Gemini (챗봇). 키가 없으면 챗봇은 낱말 맞추기(규칙)로만 답합니다.
    gemini_api_key = _env("GEMINI_API_KEY")
    gemini_model = _env("GEMINI_MODEL", "gemini-3.8-flash")
    # 기본 모델이 붐빌 때(503 · 429) 한 번 더 물어볼 가벼운 모델. 비우면 다시 묻지 않습니다.
    gemini_fallback_model = _env("GEMINI_FALLBACK_MODEL", "gemini-3.5-flash-lite")

    # 관리자 이메일들(쉼표로 구분). 구글 로그인한 이메일이 여기 있어야 /admin 주소를 쓸 수 있습니다. 비우면 관리자가 없습니다.
    admin_emails = [e.strip().lower() for e in _env("ADMIN_EMAILS").split(",") if e.strip()]

    # 이 서버를 불러도 되는 화면 주소들(쉼표로 구분). 배포한 웹·앱 주소를 여기에 추가합니다.
    allowed_origins = [o.strip() for o in _env("ALLOWED_ORIGINS", "http://localhost:3000").split(",") if o.strip()]
    # Vercel 은 배포된 서버에 VERCEL=1 을 자동으로 넣어 줍니다.
    on_vercel = bool(_env("VERCEL"))
    allowed_origin_regex = localhost_origin_regex(on_vercel=on_vercel)


settings = Settings()
