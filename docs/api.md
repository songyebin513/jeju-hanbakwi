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

### Place (실제 가게 목록: 소품샵 · 기념품샵 · 공방 · 전시)

> 2026-12-02: 학습용으로 지어낸 가게 20곳(`Shop`, `GET /shops`)은 없앴습니다. 웹·앱의 첫 화면은 이 실제 가게 목록입니다.

카카오맵에서 모은 **실제 장소** 549곳입니다(`supabase/seed_places.sql`, 2026-12-01 수집). 이름·분류·주소와 카카오맵 링크만 있습니다. 영업시간·별점 같은 최신 정보는 `kakao_url` 로 카카오맵에서 봅니다.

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
  "details": null,
  "lat": 33.514914,
  "lng": 126.527368
}
```

- `id` 는 카카오맵 장소 번호(글자)입니다.
- `lat` · `lng`: 위도 · 경도. 가게 도로명 주소를 브이월드(국토교통부) 지오코더로 바꾼 값입니다(`research/place_coords.json`, 549곳 모두 건물 번호까지 일치 확인). 좌표가 없으면 `null` 이고 근처 추천에서 빠집니다.
- `photo` 는 대부분 `null` 입니다(화면은 종류별 그림 판을 보여 줍니다). **자유 이용 라이선스를 한 장씩 확인한 공개 사진**이 있는 곳만 아래 모양으로 옵니다. 카카오맵 사진은 쓰지 않습니다.
  ```json
  { "src": "/place-photos/8045145.jpg", "alt": "이중섭미술관 건물", "credit": "찍은 사람", "license": "CC BY-SA 4.0", "source_url": "https://commons.wikimedia.org/wiki/File:..." }
  ```
  `src` 는 **웹의 `public/` 아래 경로**이고 사진 파일은 웹이 내줍니다. 관리자가 올린 사진(아래 `PUT /admin/places/{id}/photo`)은 `src` 가 Supabase Storage 의 **https 주소**입니다. 화면은 `src` 가 `https://` 로 시작하면 그대로, 아니면 웹 주소를 붙여 씁니다. 사진 아래에 `credit` · `license` · 원본 링크를 반드시 보여 줍니다.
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
| GET | `/places` | - | 실제 가게 목록 (분류·지역·이름으로 거르기, 쪽 나눔) |
| GET | `/places/{id}` | - | 실제 가게 한 곳 (없으면 404) |
| GET | `/places/areas` | - | 지역(읍·면)별 가게 수 (첫 화면 지역 지도) |
| GET | `/places/nearby` | - | 한 점(가게 · 내 위치)에서 가까운 가게 (거리 순) |
| POST | `/chat` | 필요 | 가게 추천 챗봇 (분위기 · 살 것 · 만들 것 · 볼 것 · 근처). 무료 3번, 그 뒤 본인 Gemini 키 |
| GET | `/chat/quota` | 필요 | 챗봇 무료 횟수가 몇 번 남았는지 |
| GET | `/weather` | - | 제주시·서귀포시 오늘부터 4일 날씨 |
| POST | `/agent/plan` | - | AI 일정 짜기 |
| GET | `/me` | 필요 | 로그인한 사용자 |
| DELETE | `/me` | 필요 | 계정 삭제 (사용 기록 · 동의 기록 · 찜 · 일정도 함께 삭제, 되돌릴 수 없음) |
| GET | `/me/consent` | 필요 | 개인정보 동의 상태 (지금 문서 버전에 동의했는지) |
| PUT | `/me/consent` | 필요 | 개인정보 수집·이용 동의 저장 (문서 버전 · 선택 동의) |
| GET | `/admin/places` | 관리자 | 가게 목록 · 검색 (`/places` 와 같은 조건, 쪽 기본 20) |
| POST | `/admin/places` | 관리자 | 가게 추가 → 201 + Place (id 는 서버가 `manual-…` 로 만듦) |
| PUT | `/admin/places/{id}` | 관리자 | 가게 고치기 (없으면 404) |
| PUT | `/admin/places/{id}/hidden` | 관리자 | 가게 숨기기 · 다시 보이기 (지우지 않음, 되돌릴 수 있음) |
| PUT | `/admin/places/{id}/photo` | 관리자 | 가게 사진 올리기 · 바꾸기 (가게 제공 · 직접 촬영만) |
| DELETE | `/admin/places/{id}/photo` | 관리자 | 가게 사진 빼기 (가게는 그대로) |
| GET | `/admin/users` | 관리자 | 사용자 목록 · 이메일 검색 (정지 여부 포함) |
| PUT | `/admin/users/{id}/suspension` | 관리자 | 사용자 이용 정지 · 해제 (지우지 않음) |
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
| `cursor` | `eyJ…` | 이어서 받을 위치. **처음 요청에는 보내지 않습니다.** 앞 응답의 `next_cursor` 를 그대로 보냅니다 |
| `size` | `20` | 한 번에 받는 개수(1~50, 기본 20) |

응답:

```json
{ "items": [ Spot, ... ], "total": 42, "next_cursor": "eyJ…", "size": 20 }
```

- 커서 방식입니다(아래 GET /places 의 설명과 같음). 순서는 `id` 입니다.

### GET /places

549곳이라 서버가 거르고 **커서 방식**으로 나눠 줍니다. 순서는 지역 → 이름 가나다순(같으면 `id`)입니다.

쿼리(모두 선택):

| 이름 | 예 | 뜻 |
|---|---|---|
| `category` | `소품샵` | 분류 (소품샵 · 기념품샵 · 공방 · 전시) |
| `area` | `제주시 애월읍` | 지역 (위 `area` 값과 똑같이) |
| `q` | `귤` | 이름에 들어간 글자 |
| `cursor` | `eyJ…` | 이어서 받을 위치. **처음 요청에는 보내지 않습니다.** 앞 응답의 `next_cursor` 를 그대로 보냅니다 |
| `size` | `50` | 한 번에 받는 개수(1~50, 기본 50) |

응답:

```json
{ "items": [ Place, ... ], "total": 187, "next_cursor": "eyJ…", "size": 50 }
```

- `next_cursor` 가 **`null` 이면 마지막**입니다("더 보기" 를 숨깁니다). 값이 있으면 그 값을 `cursor` 로 보내 다음 묶음을 받습니다.
- `cursor` 는 서버만 읽는 **불투명한 글자**입니다. 화면은 뜻을 풀거나 만들지 않고 받은 그대로 돌려보냅니다.
- `cursor` 는 "마지막으로 받은 가게의 위치(지역 · 이름 · id)" 라서, 받는 사이 가게가 숨겨지거나 추가돼도 **겹치거나 빠지지 않고** 이어집니다. (쪽 번호 방식과 다른 점)
- `total` 은 `cursor` 와 상관없이 같은 조건의 **전체 개수**입니다.
- **검색어 · 종류 · 지역을 바꾸면 `cursor` 를 버리고 처음부터** 받습니다. 이어 받을 때는 처음과 **같은 검색어 · 종류 · 지역**을 함께 보냅니다(다른 조건과 섞으면 결과가 틀립니다).
- 맞는 곳이 없으면 `items` 는 `[]`, `total` 은 `0`, `next_cursor` 는 `null` 입니다(오류 아님).
- 못 알아보는 `cursor` 는 `400` `{ "detail": "cursor 가 올바르지 않아요. 처음부터 다시 불러 주세요." }`. `size` 가 1~50 을 벗어나면 `422`.
- 예전의 `page` 쪽 번호는 더 이상 받지 않습니다.

### GET /places/areas

첫 화면의 **제주 지역 지도**(지역 칩 아래)에 지역마다 가게 수를 보여 주려고 씁니다. `category` · `q` 는 `/places` 와 같고, `area` 는 받지 않습니다(지도는 모든 지역을 함께 보여 줌). 가게가 0곳인 지역도 빠짐없이 13개 모두 옵니다(순서는 위 `area` 목록 순서).

```json
{ "items": [ { "area": "제주시 시내", "count": 104 }, { "area": "제주시 애월읍", "count": 120 } ], "total": 549 }
```

- `total` 은 조건에 맞는 가게 수의 합(= `/places` 의 `total`)입니다.
- 좌표를 쓰지 않습니다. 가게의 `area`(읍·면)만 세므로 지도는 위치를 대략 보여 주는 개략도입니다.

### POST /chat

**가게 추천 챗봇.** 방문객이 원하는 분위기 · 사고 싶은 것 · 만들고 싶은 것 · 보고 싶은 것 · 가려는 곳(근처)을 말하면, DB 에 있는 실제 가게(`Place`) 중에서 골라 추천합니다.

요청 (대화 전체를 화면이 들고 있다가 매번 보냅니다. 서버는 대화를 저장하지 않습니다)

```json
{ "messages": [
  { "role": "user", "text": "애월에서 귤 관련 소품 사고 싶어요" },
  { "role": "model", "text": "애월읍의 소품샵 두 곳을 추천해요..." },
  { "role": "user", "text": "만들기 체험도 할 수 있는 곳은요?" }
],
  "location": { "lat": 33.4589, "lng": 126.9412 } }
```

- `role`: `user`(방문객) 또는 `model`(챗봇). 마지막은 `user` 여야 합니다.
- `messages` 는 1~20개, `text` 는 1~500자. 어기면 `422`.
- `location`: 방문객이 "내 위치 쓰기"를 켰을 때만 보내는 지금 위치(선택). 위도 -90~90 · 경도 -180~180 이 아니면 `422`. 제주 밖이면 쓰지 않습니다. 서버는 위치를 저장 · 기록하지 않고, AI 에도 좌표 대신 "내 위치에서 몇 km"만 보냅니다.

응답

```json
{ "mode": "ai", "reply": "성산일출봉에서 약 1.2km 떨어진 ...", "near": { "name": "성산일출봉", "kind": "landmark" },
  "places": [ { "id": "103", "name": "귤밭공방", "category": "공방", "area": "제주시 애월읍", "distance_km": 1.2, "...": "Place 와 같음" } ] }
```

- `mode`: `ai`(Gemini 가 답함) 또는 `rule`(AI 키가 없거나 AI 가 실패해 낱말 맞추기로 고름). 화면은 `rule` 일 때 "간단 추천" 표시를 붙입니다.
- `places`: 추천한 가게 0~5곳. **DB 에 있는 가게만** 옵니다(AI 가 지어낸 가게 · 번호는 버림). 질문이 모호하면 `[]` 이고 `reply` 가 되묻습니다.
- `near`: 거리를 잰 기준점. 마지막 말에 관광지(성산일출봉 · 협재 · 함덕 등 36곳, `api/data/landmarks.json`)가 나오면 그 관광지(`kind: "landmark"`),
  아니면 `location` 이 있을 때 `{ "name": "내 위치", "kind": "location" }`, 아니면 앞선 말의 관광지, 모두 없으면 `null`.
  기준점이 있으면 그 점에서 가까운 가게(15km 안 가까운 40곳)만 골라 `places[].distance_km`(소수 첫째 자리)를 붙이고, 없으면 지금처럼 읍·면으로 판단하고 `distance_km` 는 `null` 입니다.
- 가격 · 영업시간은 `details` 에 있는 것만 말합니다.
- 가게 목록을 읽지 못하면(DB 오류) `503` `{ "detail": "가게 목록을 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요." }`
- 응답에는 `free_left`(서버 키로 쓸 수 있는 남은 무료 횟수, 0~3)도 붙습니다.

**로그인 · 사용량 제한** (Gemini 요금과 마구잡이 호출을 막으려고)

- 로그인이 필요합니다: `Authorization: Bearer <토큰>`. 없거나 틀리면 `401`.
- **개인정보 동의가 필요합니다**(`PUT /me/consent`). 지금 문서 버전에 동의하지 않았으면 `POST /chat` · `GET /chat/quota` 모두 `403` `{ "detail": "개인정보 수집·이용에 동의해야 챗봇을 쓸 수 있어요." }`. (무료 횟수의 403 과 같은 번호이니, 화면은 먼저 `GET /me/consent` 로 동의 여부를 봅니다.)
- **무료 3번**: 서버의 Gemini 키로 AI 가 답한 번만 셉니다(사람마다 평생 3번). AI 가 실패해 `rule` 로 답한 번은 세지 않습니다.
- **본인 키**: 무료를 다 쓰면 헤더 `X-Gemini-Key: <본인 Gemini API 키>` 를 붙여 보냅니다. 서버는 이 키로 Gemini 에 묻기만 하고 **저장 · 기록하지 않습니다**(화면이 그 기기에만 보관). 본인 키로 물은 번은 무료 횟수를 줄이지 않습니다.
- 무료를 다 썼는데 본인 키가 없으면 `403` `{ "detail": "무료 3번을 모두 썼어요. 본인 Gemini API 키를 넣으면 계속 쓸 수 있어요." }`
- 본인 키가 틀렸으면(Gemini 가 400 · 401 · 403) `400` `{ "detail": "Gemini API 키가 올바르지 않아요. 키를 다시 확인해 주세요." }`. 본인 키가 100자를 넘어도 `400`.
- **1분에 5번**: 본인 키를 써도 같은 사람이 1분 안에 5번 넘게 보내면 `429` `{ "detail": "너무 자주 보냈어요. 1분 뒤에 다시 시도해 주세요." }`
- 서버에 Gemini 키가 없으면(AI 꺼짐) 본인 키가 없을 때 무료를 세지 않고 `rule` 로 답합니다(1분 제한만 적용).
- 기록은 `chat_usage` 테이블(`supabase/migrations/009_chat_usage.sql`)에 "누가 · 언제 · 무료였는지"만 남깁니다. 대화 내용은 남기지 않습니다.

### GET /chat/quota

로그인한 사람의 챗봇 무료 횟수. 챗봇 화면이 처음 열릴 때 "무료 n번 남음"을 보여 주는 데 씁니다. 로그인하지 않았으면 `401`.

```json
{ "free_limit": 3, "free_left": 2 }
```

### GET /places/nearby

한 점에서 가까운 가게를 거리 순으로 줍니다. 가게 상세 시트의 "이 근처 다른 가게"(그 가게의 좌표 + `exclude`)에 씁니다.

| 쿼리 | 필수 | 설명 |
|---|---|---|
| `lat` · `lng` | 필수 | 기준점 위도(-90~90) · 경도(-180~180) |
| `exclude` | - | 뺄 가게 `id` (기준이 된 가게 자신) |
| `category` | - | 소품샵 · 기념품샵 · 공방 · 전시 |
| `radius_km` | - | 이 거리 안만 (0.1~30, 기본 5) |
| `limit` | - | 최대 몇 곳 (1~20, 기본 5) |

```json
{ "items": [ { "id": "1185434720", "name": "섬조각", "...": "Place 와 같음", "distance_km": 0.3 } ], "total": 42 }
```

- 직선 거리(km, 소수 첫째 자리)입니다. 걷거나 차로 가는 길의 거리와 다릅니다.
- `total` 은 반경 안의 가게 수(`limit` 로 자르기 전)입니다. 반경 안에 없으면 `items: []`, `total: 0`(오류 아님).
- 좌표가 없는 가게는 빠집니다.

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

### 관리자 `/admin/places`

`ADMIN_EMAILS`(api/.env, 쉼표 구분)에 있는 이메일로 로그인한 사람만 씁니다. 이메일은 서버가 토큰으로 Supabase 에 확인한 값입니다.
토큰이 없으면 `401`, 관리자가 아니면 `403` `{ "detail": "관리자만 쓸 수 있어요." }`.

- `GET` 은 `/places` 와 같은 `category` · `area` · `q` · `page` · `size`(최대 100, 기본 20). 응답도 같은 PlaceList.
- `POST` · `PUT` 몸: `name`(1~100자) · `category`(소품샵 · 기념품샵 · 공방 · 전시) · `area`(위 13곳) · `kakao_category` · `address` · `kakao_url`(비우거나 `https://` 로 시작, 아니면 422) · `lat`/`lng`(없으면 null) · `details`(Place.details 모양 또는 null). `id` · `photo` 는 받지 않습니다.
- 값이 허용 범위 밖이면 `422`. 좌표는 제주 안(위도 33.0~34.0 · 경도 126.0~127.0)만 받고, 위도와 경도는 둘 다 넣거나 둘 다 비워야 합니다.
- **삭제하지 않고 숨깁니다.** `PUT /admin/places/{id}/hidden` 몸 `{ "hidden": true }` → 가게의 `hidden` 이 true 가 되어 공개 주소(`/places` · `/places/{id}` · `/places/areas` · `/places/nearby` · 챗봇)에서 빠집니다. `{ "hidden": false }` 로 다시 보이게 합니다. 관리자 응답(`AdminPlace`)에만 `hidden` 이 있고 공개 `Place` 에는 없습니다. 진짜 삭제 주소(`DELETE`)는 없습니다(`405`). 칸은 `supabase/migrations/011_place_hidden.sql`.

#### 가게 사진 올리기 `PUT /admin/places/{id}/photo` · 빼기 `DELETE /admin/places/{id}/photo`

가게 주인에게 허락받은 사진이나 직접 찍은 사진을 올립니다. 카카오맵 · 블로그 등 남의 사진은 올리지 않습니다.

- 몸(JSON): `image_base64`(사진 파일을 base64 로, data: 머리 없이) · `content_type`(`image/jpeg` · `image/png` · `image/webp`) · `alt`(사진 설명 1~100자) · `credit`(찍은 사람 또는 가게 이름 1~50자) · `source`(`owner` 가게 제공 · `self` 직접 촬영) · `permission`(허락받았거나 직접 찍었음을 확인, **true 여야 함**).
- 파일은 **3MB 이하**(서버 배포 환경의 요청 크기 한도 때문). 파일 머리가 `content_type` 과 맞지 않으면 `422`.
- 서버가 Supabase Storage 공개 버킷 `place-photos` 의 `<가게 id>/<새 번호>.<jpg|png|webp>` 에 올리고, 가게의 `photo` 를 아래처럼 바꿉니다. `license` 는 `source` 에 따라 `"가게 제공(허락받음)"` 또는 `"직접 촬영"`, `src` · `source_url` 은 올린 파일의 공개 주소(https)입니다.
  ```json
  { "src": "https://<프로젝트>.supabase.co/storage/v1/object/public/place-photos/8229205/3f2a….jpg", "alt": "가게 앞모습", "credit": "가게 이름", "license": "가게 제공(허락받음)", "source_url": "(src 와 같음)" }
  ```
- 응답은 바뀐 `AdminPlace`. 가게가 없으면 `404`. 전에 올린 사진(버킷에 있던 것)은 새 사진을 저장한 뒤 버킷에서 지웁니다. 공용 · TourAPI 사진(`/place-photos/…`)은 웹 파일이라 건드리지 않습니다.
- `DELETE` 는 `photo` 를 `null` 로 바꾸고(가게는 그대로), 버킷에 있던 사진이면 파일도 지웁니다. 응답은 바뀐 `AdminPlace`.
- 버킷은 `supabase/migrations/014_place_photo_bucket.sql`.

### 관리자 AI 도우미 `/admin/ai/*` (말로 시키면 AI 가 가게를 추가 · 고치기 · 숨기기 **제안**)

관리자(위와 같은 규칙: 401 · 403)가 입력창에 "공방 ○○ 애월읍 …에 추가해줘", "△△ 소개를 이렇게 고쳐줘", "문 닫은 □□ 숨겨줘" 처럼 쓰면 AI(Gemini, 서버 키)가 **변경안**을 만듭니다. **여기서는 DB 가 바뀌지 않습니다.** 관리자가 변경안을 보고 "적용"을 눌러야 둘째 주소가 DB 에 반영합니다. (AI 가 잘못 알아들어도 DB 는 안전)

- `POST /admin/ai/propose` — 몸 `{ "message": "1~500자" }` → `{ "reply": "AI 의 한마디", "actions": [AiAction…] }` (최대 10개).
  - `AiAction`: `op`(`create` · `update` · `hide` · `show` · `add_item` · `edit_item`) · `place_id`(update · hide · show 때 서버가 이름으로 찾아 채움, create 는 null) · `place_name`(대상의 지금 이름) · `summary`(사람이 읽는 한 줄) · `fields`(create 는 PlaceInput 모양, update 는 **바꿀 칸만**, hide · show 는 null) · `problem`(적용할 수 없는 이유. 있으면 화면이 적용 단추를 막음) · `warning`(적용은 되지만 확인이 필요한 점. 예: 같은 이름의 가게가 이미 있음).
  - **물품(파는 것 · 체험 · 입장권) 추가 · 수정**: `op` 가 `add_item`(물품 한 개 추가) · `edit_item`(있는 물품의 이름 · 가격 고치기)일 때 `fields` 의 `item_name`(물품 이름) · `item_price`(가격 글자, 관리자가 말한 것만) · `item_new_name`(edit_item 에서 이름을 바꿀 때)을 씁니다. 결과는 가게의 `details.items` 에 반영되고 `details` 의 다른 칸(소개 · 분위기 · 출처)은 그대로입니다. 물품 **삭제**는 없습니다(되돌릴 수 없어서). 가격은 AI 가 짐작하지 않고 관리자가 말한 글자만 넣습니다(없으면 빈 글자). `add_item` 인데 같은 이름의 물품이 이미 있으면 `warning`, `edit_item` 인데 그 이름의 물품이 없거나 바꿀 내용이 없으면 `problem`. 물품은 가게당 최대 30개.
  - **일괄 정리**: "중복 가게 찾아서 정리해줘" · "지역이 틀린 가게 고쳐줘" · "종류가 이상한 가게 점검해줘" · "주소가 빠진 가게 알려줘" 처럼 시키면 AI 는 어떤 점검인지(`audit`: `duplicates` · `area` · `category` · `missing`)만 고르고, **어떤 가게가 문제인지는 서버가 규칙으로 찾아** 위의 `update` · `hide` 안으로 풀어 줍니다(AI 가 가게를 지어내지 않음). 가게 수가 많아도 한 번에 안은 **최대 10개**이고, 적용한 뒤 다시 시키면 다음 10개가 나옵니다. 응답 `reply` 에 찾은 전체 건수가 붙습니다.
    - `duplicates`: 같은 이름(공백 · 기호 · 대소문자 무시)이 **같은 지역**에 둘 이상 보이면, 자료가 더 많은 쪽(소개 · 사진 · 카카오 번호 · 좌표)을 남기고 나머지를 `hide` 안으로. (다른 지역의 같은 이름 지점은 중복이 아님)
    - `area`: 주소에서 읍 · 면을 뽑은 지역(`research/build_places.py` 의 `area_of` 와 같은 규칙)이 `area` 와 다르면 `update`(지역만) 안으로.
    - `category`: 카카오 업종(`kakao_category`)을 분류 표(`research/build_places.py` 의 `GROUP` 과 같은 표)에 대 본 종류가 `category` 와 다르면 `update`(종류만) 안으로. 표에 없는 업종 · 업종이 빈 가게(직접 추가)는 건너뜁니다.
    - `missing`: 보이는 가게 중 주소가 비었거나 좌표가 없는 곳을 `reply` 로만 알려 줍니다(고칠 값을 AI 가 모르므로 안은 없음).
  - 가게를 찾는 것은 AI 가 아니라 서버입니다. AI 는 대상의 **이름**만 말하고, 서버가 이름으로 검색해 **딱 한 곳**이면 `place_id` 를 채웁니다. 없으면 `problem: "그 이름의 가게를 찾지 못했어요"`, 여럿이면 `problem: "같은 이름이 여러 곳이에요 (후보 …)"`. 숨긴 가게도 찾습니다(`show` 때문).
  - AI 가 지은 값은 서버가 규칙대로 거릅니다: 종류 4가지 · 지역 13곳 밖이면 그 칸을 `problem` 으로 표시. **좌표(`lat` · `lng`)는 AI 가 만들지 않습니다**(항상 비움).
  - AI 가 답하지 못하면(키 없음 · 오류 · 붐빔) `503` `{ "detail": "AI 가 지금 답하지 못해요. 잠시 뒤 다시 시도해 주세요." }`. 규칙 방식으로 대신하지 않습니다(관리자에게는 숨기지 않음).
- `POST /admin/ai/apply` — 몸 `{ "actions": [{ "op", "place_id", "fields" }…] }` (1~10개, 화면에서 관리자가 고른 것만) → `{ "results": [{ "op", "place_id", "ok", "error", "place" }…] }`. 하나씩 `/admin/places` 와 **같은 확인**(`services/admin_places.py`)을 거치며, 한 개가 실패해도 나머지는 계속합니다. `update` 는 지금 가게 값에 `fields` 를 덮어 쓴 뒤 확인합니다. 진짜 삭제는 없습니다.

### 관리자 `/admin/users` (사용자 이용 정지 · 해제)

사용자도 지우지 않습니다. 정지하면 `user_suspensions` 표(`012_user_suspensions.sql`)에 한 줄이 생기고, **정지된 사용자는 로그인이 필요한 모든 주소가 `403` `{ "detail": "이용이 정지된 계정입니다." }`** 입니다(공개 주소는 그대로).

- `GET /admin/users` — `q`(이메일에 들어간 글자, 대소문자 무시) · `suspended_only` · `page` · `size`(기본 20). 가입이 늦은 순. 응답 항목: `id` · `email` · `created_at` · `last_sign_in_at` · `suspended` · `suspended_at` · `reason`. 로그인 서비스에서 최대 1000명까지 읽습니다.
- `PUT /admin/users/{id}/suspension` — 몸 `{ "suspended": true, "reason": "사유(200자까지, 선택)" }` 로 정지, `{ "suspended": false }` 로 해제. 없는 사용자 `404`, **자기 자신 · 다른 관리자는 정지할 수 없어 `409`**(관리자가 잠겨 풀 사람이 없어지는 것을 막음).
- 계정 · 사용 기록 · 동의 기록은 그대로입니다. (`DELETE /me` 의 본인 계정 삭제와는 별개)

### GET /me

요청 머리에 `Authorization: Bearer <구글 로그인 뒤 Supabase 가 준 access_token>` 을 넣습니다.

```json
{ "id": "사용자 UUID", "email": "user@example.com" }
```

- 토큰이 없으면 `401` `{ "detail": "로그인이 필요합니다." }`
- 토큰이 틀렸거나 만료됐으면 `401` `{ "detail": "로그인 정보가 올바르지 않거나 만료되었습니다." }`
- 서버는 이 토큰을 Supabase(`/auth/v1/user`)에 물어 사용자를 확인합니다. 그래서 서버와 웹이 **같은 Supabase 프로젝트**를 써야 합니다.

### DELETE /me

계정을 지웁니다. 스토어(애플 · 구글 플레이)가 앱 안의 계정 삭제를 요구해 만들었습니다. 지울 사용자는 토큰으로만 정하고, 쿼리 · 본문의 사용자 ID 는 무시합니다.

- 성공: `204` (본문 없음). 로그인 서비스(Supabase Auth)에서 사용자를 지우고, `chat_usage` · `user_consents` · `favorites` · `trips` 는 `auth.users` 를 `on delete cascade` 로 참조해 함께 지워집니다. **되돌릴 수 없습니다.**
- 로그인하지 않았으면 `401`. 로그인 서비스가 지우지 못하면 `503` `{ "detail": "계정을 지우지 못했어요. 잠시 뒤 다시 시도해 주세요." }`
- 이미 지워진 계정의 토큰은 그 뒤 `401` 입니다(로그인 서비스가 알아봄).

### GET /me/consent · PUT /me/consent

개인정보 처리방침 · 수집·이용 동의서에 대한 동의 기록입니다(`supabase/migrations/010_user_consents.sql`). 문서를 고쳐 다시 동의를 받아야 하면 서버의 `CONSENT_VERSION`(`api/services/consent.py`)을 올립니다. 웹(`web/src/lib/legal.ts`) · 앱(`app/lib/legal.dart`)도 같은 값을 들고 있어야 합니다. 사용자는 토큰으로만 정하고, 요청 본문의 사용자 ID 는 무시합니다.

`GET /me/consent` → 서버가 지금 요구하는 버전에 대한 상태

```json
{ "version": "2026-12-04.2", "agreed": true, "marketing": false, "agreed_at": "2026-12-04T03:00:00+00:00" }
```

- `agreed`: 지금 `version` 의 **필수 동의**를 했는지. 이전 버전에 동의했어도 `false`(다시 동의 받음). 동의한 적 없으면 `agreed: false`, `marketing: false`, `agreed_at: null`.
- `marketing`: 선택 동의(소식 안내 수신). `agreed_at`: 처음 동의한 시각.

`PUT /me/consent` 요청 `{ "version": "2026-12-04.2", "marketing": false }` → `200` 위와 같은 모양

- 필수 동의에 체크했을 때만 보냅니다(동의하지 않으면 보내지 않음. 안 보내면 `agreed: false` 그대로).
- `version` 이 서버의 현재 버전과 다르면 `409` `{ "detail": "개인정보 문서가 새로 바뀌었어요. 화면을 새로 고친 뒤 다시 동의해 주세요." }` (저장하지 않음).
- 같은 버전을 다시 보내면 선택 동의(`marketing`)만 바뀌고 `agreed_at` 은 처음 시각 그대로입니다.
- 로그인하지 않았으면 `401`.

### 찜

- `GET /me/favorites` → `[ Spot, ... ]` (최근에 찜한 순)
- `POST /me/favorites` 요청 `{ "spot_id": 12 }` → `201` `{ "spot_id": 12 }` (이미 찜했어도 201, 없는 관광지면 404)
- `DELETE /me/favorites/12` → `204` (본문 없음)

### 저장한 일정

- `GET /me/trips` → `[ { "id": 3, "title": "부모님과 제주", "itinerary": [ ... ], "created_at": "2026-12-01T03:00:00+00:00" } ]`
- `POST /me/trips` 요청 `{ "title": "부모님과 제주", "itinerary": [ ... ] }` → `201` 저장된 일정
- `DELETE /me/trips/3` → `204` (내 일정이 아니면 404)
