"""서버의 시작점. 앱을 만들고, 주소 묶음(라우터)을 끼웁니다.

실행:  uvicorn main:app --reload        (api 폴더에서)
확인:  http://localhost:8000/docs       (주소를 직접 눌러 볼 수 있는 화면)

구조 (자세한 설명은 docs/architecture.md)
  routers/   주소 — 요청을 받아 넘기고 결과를 돌려주기만 합니다 (spots: 관광지, places: 실제 가게, chat: 챗봇, me: 내 정보)
  repo.py    DB — 다른 파일은 DB 를 직접 만지지 않고 여기 함수만 부릅니다
  deps.py    주소들이 함께 쓰는 "주입할 것"
  auth.py    로그인 확인 (토큰 → Supabase 에 물어 사용자 확인)
"""

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from config import settings
from routers import admin, chat, me, places, spots, system

# 주소 목록 화면(/docs · /redoc · /openapi.json)은 내 PC 에서만 엽니다.
# 왜: 배포 서버에서 열어 두면 관리자 주소까지 모든 주소의 지도를 누구에게나 보여 주게 됩니다.
_no_docs = {"docs_url": None, "redoc_url": None, "openapi_url": None} if settings.on_vercel else {}
app = FastAPI(title="제주 한 바퀴 API", version="1.1.0", **_no_docs)

# 다른 주소의 화면(웹·앱)이 이 서버를 부를 수 있게 허락합니다.
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.allowed_origins,
    # 개발 중에만 localhost 의 어떤 포트든 허용. 배포(Vercel)에서는 꺼집니다 (config.localhost_origin_regex)
    allow_origin_regex=settings.allowed_origin_regex,
    allow_methods=["*"],
    allow_headers=["*"],
)

# 주소 묶음을 끼웁니다. 새 주소 묶음을 만들면 여기에 한 줄 더합니다.
app.include_router(system.router)   # /health
app.include_router(spots.router)    # /meta, /spots
app.include_router(places.router)   # /places (카카오맵에서 모은 실제 가게)
app.include_router(chat.router)     # /chat (가게 추천 챗봇)
app.include_router(me.router)       # /me (로그인 필요)
app.include_router(admin.router)    # /admin (관리자만: 가게 추가 · 고침 · 삭제)
