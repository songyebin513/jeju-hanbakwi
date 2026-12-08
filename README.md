# JEJU EDIT 

**목차** · [화면](#화면) · [서비스 기능](#이 서비스가 하는-일) · [배포 주소](#배포-주소) · [문서](#문서) · [처음 실행하기](#처음-실행하기) · [포트폴리오 · 발표 자료](portfolio/README.md)

> **FIND JEJU, FIND YOUR VIBE** — 카카오맵에서 모은 제주의 소품샵 · 기념품샵 · 공방 · 전시 공간 549곳을 종류와 지역으로 골라 보고, 가기 전에 분위기 · 파는 것 · 머무는 시간을 미리 보는 서비스입니다. 수업에서 웹 · 앱 · 서버를 한 걸음씩 따라 만든 **내 주제(my-jeju) 버전**입니다.

웹과 앱이 **같은 서버(`api/`)와 같은 DB**를 씁니다.

```
 web (Next.js) ─┐
                ├─►  api (FastAPI) ─►  Supabase (PostgreSQL, 구글 로그인)
 app (Flutter) ─┘          └────────►  Gemini (가게 챗봇)
```

| 폴더 | 내용 |
|---|---|
| `web/` | 웹 화면 (Next.js, Tailwind) |
| `app/` | 앱 화면 (Flutter, 안드로이드) — [앱 안내](app/README.md) |
| `api/` | 서버 (FastAPI). 가게 목록 · 상세 · 근처 가게 · 지역별 개수 · 챗봇 · 로그인 확인 |
| `supabase/` | DB 테이블 SQL(`migrations/`)과 가게 데이터(`seed_places.sql`) |
| `docs/` | 설계 · API · 디자인 · 배포 · 운영 문서 |
| `dev/` | 내 PC 에서 쓰는 개발용 DB (docker-compose) |

## 화면

| PC | 모바일 |
|---|---|
| ![PC 첫 화면](portfolio/screenshots/01-home-pc.png) | ![모바일 첫 화면](portfolio/screenshots/02-home-mobile.png) |

소개 영상 · 발표 PPT · 만든 과정(한 일 · 막힌 것과 해결)은 [portfolio/](portfolio/README.md) 에 있습니다.

## 이 서비스가 하는 일

| 기능 | 설명 |
|---|---|
| 가게 둘러보기 | 소품샵 · 기념품샵 · 공방 · 전시 549곳. 종류 · 지역(13곳) · 이름으로 거르고 30곳씩 더 보기 |
| 가게 상세 시트 | 종류별 투명 젤리 그림, 들어서면 느낌 · 파는 것 · 머무는 시간 · 알고 가면 좋은 점, 카카오맵 바로가기 |
| 이 근처 다른 가게 | 가게 좌표 기준 5km 안의 가까운 가게 |
| 가게 챗봇 | 구글 로그인 후 사용. 무료 3번, 이후엔 본인 Gemini 키로 계속 (서버 키 한도 보호) |

> 가게 이름 · 주소는 2026년 12월 1일 카카오맵 검색 결과입니다. 문을 닫거나 옮긴 곳이 있을 수 있어 화면에도 항상 안내합니다. 사진은 저작권이 있어 직접 쓰지 않고 공개 사진(출처 표기)이나 종류별 그림을 보여 줍니다. → [사진 출처](docs/photo-credits.md)

## 배포 주소

| 무엇 | 주소 |
|---|---|
| 웹 | https://jeju-hanbakwi-web-nine.vercel.app |
| 서버 | https://jeju-hanbakwi-api-eta.vercel.app (주소 목록 `/docs` 는 보안상 로컬 서버에서만 열림) |
| DB | Supabase 클라우드 (서울) |

배포 순서와 기록은 [docs/deploy.md](docs/deploy.md) 에 있습니다.

## 문서

| 문서 | 내용 |
|---|---|
| [docs/architecture.md](docs/architecture.md) | 서버 층 구조(routers → services → repo)와 설계 |
| [docs/api.md](docs/api.md) | API 주소 · 응답 모양 |
| [docs/design.md](docs/design.md) | 색 · 모서리 · 글꼴 등 디자인 기준 |
| [docs/deploy.md](docs/deploy.md) | Supabase + Vercel 배포와 my-jeju 배포 기록 |
| [docs/operations.md](docs/operations.md) | 운영 · 점검 방법 |
| [docs/place-details.md](docs/place-details.md) | 가게 시트의 분위기 · 파는 것 요약 자료 |
| [docs/shop-data.md](docs/shop-data.md) | 가게 데이터 조사 기록 |
| [docs/photo-credits.md](docs/photo-credits.md) | 사진 출처와 라이선스 |
| [docs/steps.md](docs/steps.md) | 일차별 브랜치 안내 |
| [docs/CHECKLIST.md](docs/CHECKLIST.md) | 기능별 테스트 · 확인 결과 표 |
| [docs/code-analysis-2026-11-20.md](docs/code-analysis-2026-11-20.md) | 코드 분석 기록 |
| [AGENTS.md](AGENTS.md) | AI 코딩 도구에게 주는 프로젝트 규칙 |

## 지키는 규칙

1. **화면은 서버를 거칩니다.** 웹 · 앱은 데이터를 `api/` 의 주소로만 받습니다. (Supabase 를 화면에서 직접 읽지 않음)
2. **구글 로그인만 화면이 Supabase 를 직접** 씁니다.
3. **비밀 키는 `api/.env` 에만** 둡니다. (`SUPABASE_SERVICE_ROLE_KEY`, `GEMINI_API_KEY`) 사용자가 넣은 Gemini 키는 그 기기에만 저장합니다.
4. 가게 데이터는 미리 받아 가공해 DB 에 저장해 두고, 화면이 열릴 때마다 외부를 부르지 않습니다.

## 처음 실행하기

준비물: Node.js 22 이상, Python 3.12 이상, Flutter, Supabase 프로젝트(또는 `dev/` 의 도커 DB). 폴더는 **영문 경로**에 두세요.

### 1. DB 만들기

Supabase 의 **SQL Editor** 에 [`supabase/all_in_one.sql`](supabase/all_in_one.sql) 을 붙여 넣고 Run 하거나, `supabase/migrations/` 의 `001` → `009` 를 번호 순서대로 실행한 뒤 `supabase/seed_places.sql` 을 실행합니다.

### 2. 서버 (api)

```bash
cd api
python -m venv .venv
.venv\Scripts\activate          # macOS·Linux: source .venv/bin/activate
pip install -r requirements.txt
copy .env.example .env          # macOS·Linux: cp .env.example .env  → 값 채우기
uvicorn main:app --reload --port 8000
```

http://localhost:8000/docs 에서 주소 목록을 확인합니다. 테스트는 `pip install -r requirements-dev.txt` 후 `pytest`.

### 3. 웹 (web)

```bash
cd web
npm install
copy .env.local.example .env.local   # 서버 주소 등 채우기
npm run dev
```

http://localhost:3000 에서 확인합니다. 검사: `npm run lint` · `npx tsc --noEmit` · `npm test` · `npm run build`.

### 4. 앱 (app)

```bash
cd app
flutter pub get
copy env.example.json env.json   # API_URL 등 채우기
flutter run -d chrome --dart-define-from-file=env.json
```

에뮬레이터에서는 내 PC 의 서버를 `10.0.2.2` 로 부릅니다. JDK 17 설정 등 자세한 방법은 [app/README.md](app/README.md). 검사: `flutter analyze` · `flutter test`.

## 구글 로그인 켜기

챗봇에서만 로그인을 씁니다.

1. Google Cloud 에서 OAuth 클라이언트를 만듭니다.
2. Supabase → Authentication → Providers 에서 Google 을 켜고 클라이언트 값을 넣습니다.
3. Supabase → Authentication → URL Configuration → Redirect URLs 에 웹 주소와 앱용 `jejuhanbakwi://login-callback` 을 더합니다.
4. `web/.env.local`, `app/env.json` 에 `SUPABASE_URL` 과 공개(anon) 키를 넣습니다.

## 일차별 브랜치

`main` 은 강사 완성본(샘플), `step-N` 은 N일차 수업이 끝난 상태, **`my-jeju` 가 내 주제로 만든 브랜치**입니다. 자세한 표는 [docs/steps.md](docs/steps.md).

## 내 주제로 바꾸기

| 바꾸는 것 | 고치는 파일 |
|---|---|
| 서비스 이름 · 문구 | `web/src/lib/brand.ts`, `app/lib/brand.dart` |
| 색 · 글꼴 | `web/src/app/globals.css`, `app/lib/theme.dart` |
| 가게 데이터 | `supabase/seed_places.sql`, `api/data/` |

## 쓰는 외부 서비스

카카오맵(가게 목록 수집) · Google Gemini(챗봇) · Supabase(DB · 구글 로그인) · Vercel(웹 · 서버 배포) · 브이월드(주소 → 좌표). 무료 등급 한도 안에서 씁니다.
