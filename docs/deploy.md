# 배포 안내 — Supabase + Vercel (무료 등급)

로컬에서 다 확인한 뒤에 올립니다. 순서는 **DB → 서버 → 웹 → 앱** 입니다.
앞 단계의 주소가 뒤 단계의 설정 값이 되기 때문입니다.

> 이 문서의 절차는 아직 실제 배포로 끝까지 확인하지 않았습니다. 대시보드 화면의 이름은 바뀔 수 있으니, 다르면 비슷한 이름을 찾으세요. 무료 등급의 한도(프로젝트 수, 사용량, 응답 시간 제한)도 자주 바뀌므로 각 서비스의 요금 안내에서 확인하세요.

> **my-jeju 가지는 실제로 배포해 확인했습니다 (2026-12-01).** 아래 "my-jeju 배포 기록"을 먼저 보세요.

## my-jeju 배포 기록 (2026-12-01, 실제로 해 본 순서)

이 가지에는 `tools/` 가 없어서, 위 절차 대신 아래처럼 했습니다. GitHub 연결 없이 **내 PC 의 코드를 Vercel CLI 로 바로 올렸습니다.**

| 무엇 | 주소 |
|---|---|
| 웹 | https://jeju-hanbakwi-web-nine.vercel.app |
| 서버 | https://jeju-hanbakwi-api-eta.vercel.app (주소 목록 `/docs` 는 보안상 로컬 서버에서만 열림) |
| DB | Supabase 클라우드 프로젝트 (서울) |

1. **DB** — Supabase SQL Editor 에 [`supabase/all_in_one.sql`](../supabase/all_in_one.sql) 을 통째로 붙여 넣고 Run. (001 → 002 → 003 → 관광지 12건 → 소품샵 20곳)
2. **키 보관** — Project Settings 의 주소와 비밀 키를 `api/.env.cloud` 에 적음 (git 에 안 올라감). 로컬 개발용 `api/.env`(도커 DB)는 그대로 둠.
3. **Vercel 로그인** — `npx vercel login` → 브라우저에서 승인.
4. **서버** — `api` 폴더에서:

```bash
npx vercel project add jeju-hanbakwi-api
npx vercel link --yes --project jeju-hanbakwi-api
npx vercel env add SUPABASE_URL production
npx vercel env add SUPABASE_SERVICE_ROLE_KEY production
npx vercel env add ALLOWED_ORIGINS production
npx vercel deploy --prod
```

`env add` 는 값을 물어보면 붙여 넣습니다. 값을 바꿀 때는 끝에 `--force` 를 붙이고, **다시 deploy** 해야 반영됩니다.

5. **웹** — `web` 폴더에서 같은 방식으로 `jeju-hanbakwi-web` 프로젝트를 만들고 `NEXT_PUBLIC_API_URL` 에 서버 주소를 넣은 뒤 `npx vercel deploy --prod`.
6. **CORS** — 서버의 `ALLOWED_ORIGINS` 를 `<웹 주소>,http://localhost:3000` 으로 바꾸고 서버를 다시 deploy.
   배포된 서버는 "localhost 아무 포트나" 허락하지 않습니다(보안). 앱을 크롬(`flutter run -d chrome`)으로 볼 때는 로컬 서버(`localhost:8000`)를 켜고 `env.json` 의 `API_URL` 을 비워 쓰세요.

| 막힌 곳 | 원인 | 해결 |
|---|---|---|
| 서버 배포는 "Ready" 인데 모든 주소가 404 `NOT_FOUND` | CLI 로 만든 프로젝트는 프레임워크가 "Other" 라 파이썬을 빌드하지 않음 (빌드 30ms) | `api/vercel.json` 에 `"framework": "fastapi"`, `web/vercel.json` 에 `"framework": "nextjs"` |
| `vercel env rm` 이 실패 | CLI 오류 | `vercel env add 이름 production --force` 로 덮어씀 |
| 비밀 파일이 올라갈까 걱정 | CLI 는 폴더를 통째로 올림 | `api/.vercelignore`, `web/.vercelignore` 에 `.env*`·`.venv`·`node_modules` 제외 |

확인한 것: `/health` 200, `/shops` 20곳, `/shops/shop-01` 200, 없는 id 404, `/spots` 12건, 웹 주소에서 CORS 허용 헤더, 웹 첫 화면이 배포 서버 `/shops` 를 불러 카드 20장·사진·상세 시트 표시.
아직 못 한 것: ⏳ 구글 로그인(공개 키·Google OAuth 설정 전), ⏳ 휴대폰 폭 화면.

**실제 가게 목록 `/places` 더하기 (2026-12-01)** — 이미 배포한 DB 에 테이블을 더할 때의 순서입니다.

1. Supabase SQL Editor 에서 `supabase/migrations/004_places.sql` → `supabase/seed_places.sql` 순서로 실행합니다. (서버의 비밀 키로는 테이블을 만들 수 없어서 사람이 합니다)
2. `api` 폴더에서 `npx vercel deploy --prod`.
3. 배포 주소의 `/places` 가 `"total": 549` 인지 봅니다.

**실제 가게 공개 사진 더하기 (2026-12-01)** — 순서가 중요합니다. 서버가 `photo` 칸을 읽으므로 **SQL 을 먼저** 실행해야 합니다(거꾸로 하면 `/places` 가 오류).

1. Supabase SQL Editor 에서 `supabase/migrations/005_place_photos.sql` → `supabase/seed_places.sql` 순서로 실행.
2. `api` 폴더에서 `npx vercel deploy --prod` → `/places/8229205` 에 `photo` 가 있는지 봅니다.
3. `web` 폴더에서 `npx vercel deploy --prod` (사진 파일 `public/place-photos/` 이 웹과 함께 올라갑니다).

참고: SQL 명령처럼 생긴 검색어(`'; drop table …`)는 Supabase 앞단 방화벽(Cloudflare)이 DB 에 닿기 전에 403 으로 막습니다. 서버(`repo.list_places`)는 검색어가 있을 때의 403 을 "찾은 것 없음"(빈 목록)으로 돌려줍니다. 로컬 도커 DB 에는 이 방화벽이 없어서 배포 주소에서만 볼 수 있습니다.


## 준비물

| 계정 | 쓰는 곳 |
|---|---|
| GitHub | 코드 저장소 (이 저장소를 Fork 한 내 저장소) |
| Supabase | DB, 구글 로그인 |
| Vercel | 서버·웹·앱 배포 (GitHub 계정으로 가입) |
| Google AI Studio | AI 키 (없어도 됨 — 규칙 방식으로 동작) |
| Google Cloud | 구글 로그인용 OAuth 클라이언트 |

## 1. DB — Supabase

1. 새 프로젝트를 만듭니다. **지역은 Northeast Asia (Seoul)** 을 고릅니다.
2. SQL Editor 에서 [`supabase/migrations/`](../supabase/migrations) 의 파일을 **번호 순서대로** 붙여 넣고 실행합니다 (001 → 002).
3. Project Settings 의 API 화면에서 세 값을 적어 둡니다.

| 값 | 어디에 쓰나 | 공개해도 되나 |
|---|---|---|
| Project URL | 서버·웹·앱 | 됨 |
| 공개 키 (anon 또는 publishable) | 웹·앱 — 로그인에만 | 됨 |
| 비밀 키 (service_role 또는 secret) | **서버에만** | **안 됨** |

4. 내 PC 의 `api/.env` 를 이 프로젝트 값으로 바꾸고 데이터를 넣습니다.

```bash
python -m tools.sync_spots --sample
```

Supabase 의 Table Editor 에서 `spots` 에 68줄이 들어갔는지 봅니다.

## 2. 서버 — Vercel 프로젝트 ①

1. Vercel 에서 **Add New → Project** → 내 저장소를 고릅니다.
2. **Root Directory 를 `api`** 로 지정합니다. (가장 자주 빠뜨리는 곳)
3. Environment Variables 에 넣습니다.

| 이름 | 값 |
|---|---|
| `SUPABASE_URL` | Supabase Project URL |
| `SUPABASE_SERVICE_ROLE_KEY` | Supabase 비밀 키 |
| `GEMINI_API_KEY` | AI 키 (없으면 비워 둠) |
| `ALLOWED_ORIGINS` | 일단 비워 두고, 3·4단계 뒤에 웹·앱 주소를 넣음 |

4. Deploy 를 누르고, 끝나면 주소(예: `https://jeju-api-xxxx.vercel.app`)를 적어 둡니다.
5. 브라우저에서 확인합니다.

| 주소 | 기대하는 결과 |
|---|---|
| `/health` | `{"status":"ok"}` |
| `/status` | `database: "ok"`, `spots: 68`, `photos: 55` |
| `/docs` | 404 (배포 서버는 보안상 주소 목록을 닫음. 로컬 `localhost:8000/docs` 에서 봄) |
| `/spots/1` | `image_url` 이 `https://` 로 시작 |

`image_url` 이 `http://` 로 나오면 환경변수 `PUBLIC_API_URL` 에 서버 주소를 넣고 다시 배포합니다.

서버가 도는 지역은 [`api/vercel.json`](../api/vercel.json) 에서 서울(`icn1`)로 정해 두었습니다. DB 와 서버가 같은 지역에 있어야 빠릅니다. Supabase 를 다른 지역에 만들었다면 이 값을 그 지역에 맞춥니다.

## 3. 웹 — Vercel 프로젝트 ②

1. 다시 **Add New → Project** → 같은 저장소 → **Root Directory 를 `web`** 으로.
2. Environment Variables:

| 이름 | 값 |
|---|---|
| `NEXT_PUBLIC_API_URL` | 2단계의 서버 주소 |
| `NEXT_PUBLIC_SUPABASE_URL` | Supabase Project URL |
| `NEXT_PUBLIC_SUPABASE_ANON_KEY` | Supabase 공개 키 |

`NEXT_PUBLIC_` 으로 시작하는 값은 브라우저에 그대로 보입니다. **비밀 키를 넣지 마세요.**

3. Deploy 후 주소(예: `https://jeju-web-xxxx.vercel.app`)를 적어 둡니다.
4. 서버 프로젝트(①)의 `ALLOWED_ORIGINS` 에 이 주소를 넣고, 서버를 **다시 배포**합니다. (환경변수는 다시 배포해야 반영됩니다)

## 4. 구글 로그인

1. Google Cloud Console 에서 OAuth 클라이언트(웹 애플리케이션)를 만들고, 승인된 리디렉션 URI 에 `https://<프로젝트>.supabase.co/auth/v1/callback` 을 넣습니다.
2. Supabase 의 Authentication → Providers → Google 에 클라이언트 ID 와 비밀을 넣습니다.
3. Supabase 의 Authentication → URL Configuration 에서:

| 항목 | 값 |
|---|---|
| Site URL | 웹 주소 |
| Redirect URLs | `http://localhost:3000/my`, `http://localhost:3000/planner`, `<웹 주소>/my`, `<웹 주소>/planner`, `com.goldmagnet.jejuhanbakwi://login-callback` |

Redirect URLs 에 없는 주소로는 돌아오지 못합니다. 로그인 뒤 엉뚱한 화면이 열리면 여기를 먼저 봅니다.

## 5. 앱 (Flutter)

### 웹 빌드를 올리기 — Vercel 프로젝트 ③

Vercel 에는 Flutter 가 없어서, 내 PC 에서 빌드한 결과 폴더를 올립니다.

```bash
flutter build web --dart-define=API_URL=https://<서버 주소> --dart-define=SUPABASE_URL=https://<프로젝트>.supabase.co --dart-define=SUPABASE_ANON_KEY=<공개 키>
```

```bash
npx vercel deploy build/web --prod
```

처음 실행하면 로그인과 프로젝트 이름을 묻습니다. 끝나면 나오는 주소를 서버의 `ALLOWED_ORIGINS` 와 Supabase 의 Redirect URLs 에 더합니다.

### 안드로이드 설치 파일

```bash
flutter build apk --dart-define-from-file=env.json
```

`env.json` 의 `API_URL` 을 배포한 서버 주소로 바꾼 뒤 빌드합니다. 결과는 `build/app/outputs/flutter-apk/app-release.apk` 입니다.

## 6. 올린 뒤 확인

내 PC 에서 배포한 서버를 실측 점검합니다.

```bash
python -m tools.check_live --api https://<서버 주소>
```

웹에서 로그인한 뒤의 흐름까지 보려면, 브라우저 개발자 도구의 Application → Local Storage 에서 `sb-...-auth-token` 의 `access_token` 을 복사해 `--token` 에 넣습니다.

| 확인할 것 | 방법 |
|---|---|
| 웹 홈에 날씨와 사진이 나온다 | 웹 주소 열기 |
| 탐색의 검색·필터·지도 | 웹에서 눌러 보기 |
| 구글 로그인 → 찜 → 내 여행 | 웹에서 |
| AI 일정이 응답 시간 제한 안에 온다 | 2~3일 일정을 요청해 보기. 실측 점검이 25초를 넘으면 경고함 |
| 일정 날짜가 오늘(한국 날짜)부터다 | 오전 9시 전에 시작 날짜 없이 짜 보기 |

## 자주 막히는 곳

| 증상 | 원인 | 해결 |
|---|---|---|
| Vercel 빌드가 "No framework detected" 또는 엉뚱한 것을 빌드 | Root Directory 를 안 정함 | 프로젝트 Settings → General → Root Directory |
| 웹에서 "서버에 연결할 수 없어요" | `NEXT_PUBLIC_API_URL` 이 비었거나, 서버의 `ALLOWED_ORIGINS` 에 웹 주소가 없음 | 값을 넣고 **다시 배포** |
| `/status` 의 `database` 가 `error` | Supabase 주소·비밀 키가 틀렸거나 SQL 을 실행하지 않음 | 1단계 다시 |
| `/status` 의 `spots` 가 0 | 데이터를 넣지 않음 | `python -m tools.sync_spots --sample` |
| 로그인 뒤 처음 화면으로 돌아감 | Redirect URLs 에 그 주소가 없음 | 4단계 표 |
| AI 일정이 "간단 추천"으로만 나옴 | AI 키가 없거나 한도 초과, 또는 모델 이름이 바뀜 | `/status` 의 `ai`, Vercel 의 서버 로그, `GEMINI_MODEL` |
| 며칠 뒤 DB 가 응답하지 않음 | 무료 Supabase 프로젝트는 오래 쓰지 않으면 일시 정지됨 | Supabase 대시보드에서 다시 켜기 |
| 사진이 안 나옴 | 사진 주소가 `http://` 로 나옴 | `PUBLIC_API_URL` 설정 |

## 다시 배포하기

`main` 브랜치에 푸시하면 Vercel 이 서버와 웹을 자동으로 다시 배포합니다.
환경변수만 바꿨을 때는 Vercel 의 Deployments 에서 **Redeploy** 를 눌러야 반영됩니다.
앱의 웹 빌드는 5단계의 두 명령을 다시 실행합니다.

**실제 가게 요약(details) 더하기 (2026-12-02)** — 사진 때와 같이 **SQL 먼저**: Supabase SQL Editor 에서 `supabase/migrations/006_place_details.sql` → `supabase/seed_places.sql` 실행 → `api` 배포 → `web` 배포.

**지어낸 가게 20곳(미리 보기) 없애기 (2026-12-02)** — 화면이 먼저 `/shops` 를 그만 부르도록 순서를 지킵니다.

1. `web` 배포(첫 화면 = 실제 가게) → 2. `api` 배포(`/shops` 없어짐) → 3. Supabase SQL Editor 에서 `supabase/migrations/007_drop_shops.sql` 실행(`shops` 테이블 지움, 되돌릴 수 없음).
앱은 새로 빌드해 설치해야 미리 보기 탭이 사라집니다(이미 설치된 예전 앱은 미리 보기 탭에서 오류 상자를 보여 줍니다).
