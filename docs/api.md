# API 명세 — 제주 한 바퀴

웹(Next.js)과 앱(Flutter)이 함께 쓰는 약속입니다. 서버(FastAPI)는 이 문서대로 응답합니다.

- 로컬 주소: `http://localhost:8000` (안드로이드 에뮬레이터에서는 `http://10.0.2.2:8000`)
- 직접 눌러 보기: `http://localhost:8000/docs`
- 모든 응답은 JSON, 오류는 `{ "detail": "설명" }`
- 로그인이 필요한 주소는 `Authorization: Bearer <Supabase 액세스 토큰>` 헤더가 있어야 하고, 없거나 틀리면 `401`

## 자료 모양

### Spot (관광지)

```json
{
  "id": 1,
  "title": "성산일출봉",
  "category": "관광지",
  "area": "동부",
  "address": "제주특별자치도 서귀포시 성산읍 일출로 284-12",
  "lat": 33.4581,
  "lng": 126.9426,
  "image_url": null,
  "image_credit": null,
  "image_source_url": null,
  "overview": "긴 소개 글",
  "one_liner": "한 줄 소개",
  "theme_tags": ["오름", "바다", "사진"],
  "indoor": false
}
```

- `image_url` 은 `null` 일 수 있습니다(화면은 대체 그림을 보여 줍니다). 값이 있으면 항상 `http` 로 시작하는 완성된 주소입니다. 우리 서버에 있는 사진은 요청이 들어온 서버 주소가 앞에 붙어 옵니다(예: `http://localhost:8000/photos/S001.jpg`, 에뮬레이터에서는 `http://10.0.2.2:8000/photos/S001.jpg`).
- `image_credit` 은 사진의 저작자와 라이선스입니다(예: `"홍길동 · CC BY-SA 4.0"`). 값이 있으면 **상세 화면의 사진 아래에 반드시 보여 줍니다.** `image_source_url` 이 있으면 그 글자를 원본 쪽으로 가는 링크로 만듭니다. 둘 다 `null` 일 수 있습니다.
- `category`: 관광지 · 문화시설 · 축제 · 레포츠 · 쇼핑 · 음식점
- `area`: 제주시 · 서귀포시 · 동부 · 서부

### Shop (소품샵 · 기념품샵 · 공방 · 책방 · 전시)

가기 전에 분위기 · 파는 물건 · 머무는 시간을 미리 보는 화면(웹 첫 화면)에 씁니다. 지금 DB 의 가게 20곳은 **학습용으로 지어낸 가상의 가게**입니다(`supabase/seed_shops.sql`).

```json
{
  "id": "shop-01",
  "name": "귤빛 상점",
  "category": "소품샵",
  "area": "구좌·성산",
  "mood": "귤빛",
  "one_liner": "귤로 만든 작은 물건을 모아 둔 노란 가게",
  "atmosphere": "들어서면 어떤 느낌인지 두세 문장",
  "keywords": ["아기자기", "향긋함"],
  "items": [{ "name": "귤껍질 향 캔들", "price": "1만~2만 원" }],
  "stay": "20분쯤",
  "tip": "알고 가면 좋은 것",
  "photo": {
    "src": "/shops/shop-01.jpg",
    "alt": "주황색 귤 한 알",
    "credit": "StockyPics",
    "license": "CC0",
    "source_url": "https://www.flickr.com/photos/..."
  }
}
```

- `category`: 소품샵 · 기념품샵 · 공방 · 책방·문구 · 전시
- `area`: 제주시 · 애월·한림 · 구좌·성산 · 서귀포·중문
- `mood`: 바다 · 귤빛 · 현무암 · 오름 · 유채
- `items[].price` 는 대강의 가격대 글자입니다(숫자 아님).
- `photo` 는 `null` 일 수 있습니다(화면은 분위기 색 판을 보여 줍니다). `src` 는 **웹의 `public/` 아래 경로**이고, 사진 파일은 웹이 내줍니다. 사진 아래에 `credit` · `license` · 원본 링크를 보여 줍니다.

### Place (실제 가게 목록: 소품샵 · 기념품샵 · 공방 · 전시)

카카오맵에서 모은 **실제 장소** 549곳입니다(`supabase/seed_places.sql`, 2026-12-01 수집). `Shop` 처럼 분위기·파는 물건 설명은 없고, 이름·분류·주소와 카카오맵 링크만 있습니다. 영업시간·별점 같은 최신 정보는 `kakao_url` 로 카카오맵에서 봅니다.

```json
{
  "id": "1185434720",
  "name": "섬조각",
  "category": "소품샵",
  "area": "제주시 시내",
  "kakao_category": "인테리어장식판매",
  "address": "제주특별자치도 제주시 중앙로7길 25 1층",
  "kakao_url": "https://place.map.kakao.com/1185434720",
  "photo": null,
  "details": null
}
```

- `id` 는 카카오맵 장소 번호(글자)입니다.
- `photo` 는 대부분 `null` 입니다(화면은 종류별 그림 판을 보여 줍니다). **자유 이용 라이선스를 한 장씩 확인한 공개 사진**이 있는 곳만 `Shop.photo` 와 같은 모양으로 옵니다. 카카오맵 사진은 쓰지 않습니다.
  ```json
  { "src": "/place-photos/8045145.jpg", "alt": "이중섭미술관 건물", "credit": "찍은 사람", "license": "CC BY-SA 4.0", "source_url": "https://commons.wikimedia.org/wiki/File:..." }
  ```
  `src` 는 **웹의 `public/` 아래 경로**이고 사진 파일은 웹이 내줍니다. 사진 아래에 `credit` · `license` · 원본 링크를 반드시 보여 줍니다.
- `details` 는 대부분 `null` 입니다. **웹 자료(공식 사이트·관광정보·기사·블로그)를 직접 읽고 요약한 곳**만 아래 모양으로 옵니다. 지어낸 내용은 없고, 모르는 칸은 `""` 또는 `[]` 입니다. 카카오맵·네이버지도 리뷰는 쓰지 않습니다.
  ```json
  {
    "one_liner": "옛 통신 벙커 안을 명화 영상으로 채운 몰입형 전시",
    "atmosphere": "들어서면 어떤 느낌인지 2~3문장",
    "items": [{ "name": "입장권 (성인)", "price": "1만 9천 원 (2026년 트립닷컴 가이드 기준)" }],
    "stay": "1~2시간",
    "tip": "알고 가면 좋은 것",
    "note": "출처가 오래됐거나 확인 못 한 점 (없으면 \"\")",
    "checked_at": "2026-12-01",
    "sources": [{ "title": "빛의 벙커 (트립닷컴 블로그)", "url": "https://...", "date": "2026-05" }]
  }
  ```
  `items[].price` 는 출처에 나온 경우에만 있는 대강의 가격 글자이고, 어느 해 자료인지 함께 적혀 있습니다. 화면은 요약이라는 것과 `checked_at`, 출처 링크를 함께 보여 줍니다.
- `category`: 소품샵 · 기념품샵 · 공방 · 전시 (카카오맵 업종으로 나눈 것이라 조금 섞여 있을 수 있습니다)
- `area`: 읍·면 단위입니다. 읍·면이 아닌 곳은 `제주시 시내` · `서귀포시 시내`.
  제주시 시내 · 제주시 애월읍 · 제주시 한림읍 · 제주시 한경면 · 제주시 조천읍 · 제주시 구좌읍 · 제주시 우도면 · 서귀포시 시내 · 서귀포시 대정읍 · 서귀포시 안덕면 · 서귀포시 남원읍 · 서귀포시 표선면 · 서귀포시 성산읍
- `kakao_category` 는 카카오맵에 등록된 업종 그대로입니다(예: 인테리어장식판매, 도자기, 화랑).

### Itinerary (일정)

```json
[
  {
    "day": 1,
    "date": "2026-12-01",
    "weather": "비",
    "items": [
      { "time": "오전", "spot_id": 12, "title": "아쿠아플라넷 제주", "reason": "비가 와도 즐길 수 있는 실내 코스" }
    ]
  }
]
```

- `time`: 오전 · 점심 · 오후 · 저녁
- `date`, `weather` 는 `null` 일 수 있습니다.

## 주소 목록

| 방법 | 주소 | 로그인 | 설명 |
|---|---|---|---|
| GET | `/health` | - | `{ "status": "ok" }` |
| GET | `/status` | - | 무엇이 연결됐는지 (운영 확인용) |
| GET | `/meta` | - | 화면에서 쓰는 선택지 |
| GET | `/spots` | - | 관광지 목록 |
| GET | `/spots/{id}` | - | 관광지 한 곳 (없으면 404) |
| GET | `/shops` | - | 소품샵 · 공방 · 전시 목록 (전부) |
| GET | `/shops/{id}` | - | 가게 한 곳 (없으면 404) |
| GET | `/places` | - | 실제 가게 목록 (분류·지역·이름으로 거르기, 쪽 나눔) |
| GET | `/places/{id}` | - | 실제 가게 한 곳 (없으면 404) |
| GET | `/weather` | - | 제주시·서귀포시 오늘부터 4일 날씨 |
| POST | `/agent/plan` | - | AI 일정 짜기 |
| GET | `/me` | 필요 | 로그인한 사용자 |
| GET | `/me/favorites` | 필요 | 찜한 관광지 목록 |
| POST | `/me/favorites` | 필요 | 찜 추가 |
| DELETE | `/me/favorites/{spot_id}` | 필요 | 찜 삭제 |
| GET | `/me/trips` | 필요 | 저장한 일정 목록 |
| POST | `/me/trips` | 필요 | 일정 저장 |
| DELETE | `/me/trips/{id}` | 필요 | 일정 삭제 |

### GET /status

배포한 뒤 문제가 생기면 가장 먼저 여는 주소입니다. 키 값은 나오지 않고 "있다/없다"만 나옵니다.

```json
{ "database": "ok", "spots": 68, "ai": "ai", "login": "on", "photos": 55 }
```

- `database`: `ok` 또는 `error`(DB 주소·키가 틀렸거나 테이블이 없음). `error` 면 `spots` 는 `null`.
- `spots`: 관광지 수. `0` 이면 데이터를 아직 넣지 않은 것.
- `ai`: `ai`(AI 키가 있어 AI 로 일정을 짬) 또는 `rule`(키가 없어 규칙으로만 짬).
- `login`: `on` 또는 `off`(Supabase 설정이 비어 있음).
- `photos`: 서버에 들어 있는 사진 수.

### GET /meta

```json
{
  "themes": ["바다", "오름", "숲", "폭포", "박물관", "체험", "카페", "시장", "역사", "아이와", "사진", "드라이브"],
  "areas": ["제주시", "서귀포시", "동부", "서부"],
  "categories": ["관광지", "문화시설", "축제", "레포츠", "쇼핑", "음식점"]
}
```

### GET /spots

쿼리(모두 선택):

| 이름 | 예 | 뜻 |
|---|---|---|
| `q` | `폭포` | 이름·한 줄 소개에서 찾기 |
| `theme` | `바다` | 테마 태그 하나 |
| `area` | `동부` | 지역 |
| `category` | `관광지` | 분류 |
| `indoor` | `true` / `false` | 실내 / 실외 |
| `page` | `1` | 쪽 번호(1부터) |
| `size` | `20` | 한 쪽 개수(1~50, 기본 20) |

응답:

```json
{ "items": [ Spot, ... ], "total": 42, "page": 1, "size": 20 }
```

### GET /shops

가게를 `id` 순서로 **전부** 돌려줍니다(20곳 정도라 쪽을 나누지 않습니다). 종류 · 지역 · 분위기 · 검색어로 거르는 것은 화면이 합니다(`web/src/lib/shops.ts` 의 `findShops`).

```json
{ "items": [Shop, ...], "total": 20 }
```

### GET /shops/{id}

`id` 는 `"shop-01"` 같은 글자입니다. 없으면 `404`.

### GET /places

549곳이라 서버가 거르고 쪽을 나눕니다. 순서는 지역 → 이름 가나다순입니다.

쿼리(모두 선택):

| 이름 | 예 | 뜻 |
|---|---|---|
| `category` | `소품샵` | 분류 (소품샵 · 기념품샵 · 공방 · 전시) |
| `area` | `제주시 애월읍` | 지역 (위 `area` 값과 똑같이) |
| `q` | `귤` | 이름에 들어간 글자 |
| `page` | `1` | 쪽 번호(1부터) |
| `size` | `50` | 한 쪽 개수(1~100, 기본 50) |

응답:

```json
{ "items": [ Place, ... ], "total": 187, "page": 1, "size": 50 }
```

- 맞는 곳이 없으면 `items` 는 `[]`, `total` 은 `0` 입니다(오류 아님).
- 마지막 쪽을 넘는 `page` 를 주면 `items` 는 `[]` 이고 `total` 은 전체 개수 그대로입니다(오류 아님).
- `page` 가 0 이하이거나 `size` 가 범위를 벗어나면 `422`.

### GET /places/{id}

`id` 는 카카오맵 장소 번호(글자)입니다. 없으면 `404`.

### GET /weather

```json
{
  "rainy_today": true,
  "message": "오늘 제주는 비 소식이 있어요. 실내 코스를 추천해요.",
  "areas": [
    {
      "area": "제주시",
      "days": [
        { "date": "2026-12-01", "label": "비", "icon": "rain", "temp_min": 8.1, "temp_max": 12.4, "rain_prob": 80 }
      ]
    },
    { "area": "서귀포시", "days": [ ... ] }
  ]
}
```

- `icon`: `sun` · `cloud` · `rain` · `snow` · `fog`
- `days` 는 오늘부터 4일. 날씨 서비스가 응답하지 않으면 `503`.

### POST /agent/plan

요청:

```json
{ "message": "부모님과 2박 3일, 많이 걷지 않는 코스", "days": 2, "companions": "부모님", "start_date": "2026-12-01" }
```

- `message` 필수(1~500자). `days` 1~3(기본 2). `companions`, `start_date` 는 선택.

응답:

```json
{
  "mode": "ai",
  "answer": "짧은 설명 글",
  "itinerary": [ ... Itinerary ... ],
  "sources": [ Spot, ... ]
}
```

- `mode`: `ai`(AI 가 짠 일정) 또는 `rule`(AI 를 쓸 수 없을 때 규칙으로 짠 일정). 화면은 `rule` 일 때 "간단 추천" 표시를 붙입니다.
- `sources` 는 일정에 나온 관광지입니다. 일정의 `spot_id` 는 항상 `sources` 안에 있습니다.
- 하루 안의 항목은 오전 → 점심 → 오후 → 저녁 순으로 옵니다.
- 글에서 말한 관광지는 먼저 넣습니다(규칙 방식은 하루 3곳까지). 다 넣지 못하면 `answer` 에 넣지 못한 곳을 적어 줍니다.

### GET /me

요청 머리에 `Authorization: Bearer <구글 로그인 뒤 Supabase 가 준 access_token>` 을 넣습니다.

```json
{ "id": "사용자 UUID", "email": "user@example.com" }
```

- 토큰이 없으면 `401` `{ "detail": "로그인이 필요합니다." }`
- 토큰이 틀렸거나 만료됐으면 `401` `{ "detail": "로그인 정보가 올바르지 않거나 만료되었습니다." }`
- 서버는 이 토큰을 Supabase(`/auth/v1/user`)에 물어 사용자를 확인합니다. 그래서 서버와 웹이 **같은 Supabase 프로젝트**를 써야 합니다.

### 찜

- `GET /me/favorites` → `[ Spot, ... ]` (최근에 찜한 순)
- `POST /me/favorites` 요청 `{ "spot_id": 12 }` → `201` `{ "spot_id": 12 }` (이미 찜했어도 201, 없는 관광지면 404)
- `DELETE /me/favorites/12` → `204` (본문 없음)

### 저장한 일정

- `GET /me/trips` → `[ { "id": 3, "title": "부모님과 제주", "itinerary": [ ... ], "created_at": "2026-12-01T03:00:00+00:00" } ]`
- `POST /me/trips` 요청 `{ "title": "부모님과 제주", "itinerary": [ ... ] }` → `201` 저장된 일정
- `DELETE /me/trips/3` → `204` (내 일정이 아니면 404)
