# 제주 한 바퀴 — 앱 (Flutter)

웹(`web/`)의 첫 화면(실제 가게 목록)을 앱으로 옮긴 것입니다. 데이터는 웹과 똑같이 서버(`api/`)의 주소에서 받습니다.

| 화면 | 웹 주소 | 하는 일 |
|---|---|---|
| 실제 가게 | `/` | 카카오맵에서 모은 실제 가게 549곳 목록 (`GET /places`, 30곳씩 더 보기) |

> 2026-12-02: 지어낸 가게 20곳의 "미리 보기" 탭은 없앴습니다(화면이 하나라 아래 탭도 없음).
> main 가지의 샘플 앱에 있던 홈 · 탐색 · AI 플래너 · 기업 주제 · 내 여행은 이 가지의 서버에 주소가 없어 넣지 않았습니다.
> 2026-12-03: 구글 로그인은 챗봇(로그인 필요 · 무료 3번 · 본인 Gemini 키)에만 씁니다. `env.json` 에 `SUPABASE_URL` · `SUPABASE_ANON_KEY`(공개 키)를 넣어야 켜지고,
> Supabase 대시보드의 Authentication → URL Configuration → Redirect URLs 에 `jejuhanbakwi://login-callback` 을 더해야 로그인 뒤 앱으로 돌아옵니다.

## 처음 한 번 준비 (안드로이드)

Flutter 3.50 은 Gradle 9 를 쓰므로 **JDK 17** 이 필요합니다(Android Studio 에 든 JDK 25 는 맞지 않음).

```powershell
flutter config --jdk-dir="C:\경로\jdk-17"     # JDK 17 폴더 (예: Temurin 17)
flutter doctor -v                             # "Java version ... 17" 인지 확인
flutter emulators                             # 만들어 둔 에뮬레이터 이름 보기
```

처음 빌드할 때 NDK 가 없다는 오류가 나면 Android Studio 의 SDK Manager → SDK Tools 에서 NDK(Side by side) `28.2.13676358` 을 설치하세요.

## 실행 방법

```powershell
cd app
flutter pub get
copy env.example.json env.json                # 맥·리눅스는 cp

# 1) 에뮬레이터 켜기 (켜질 때까지 30초~1분)
flutter emulators --launch Medium_Phone_API_37.0
flutter devices                               # emulator-5554 가 보이면 준비 끝

# 2) 앱 실행 (서버 · 웹이 내 PC 에서 켜져 있어야 함: API 8000, 웹 3000)
flutter run -d emulator-5554 --dart-define-from-file=env.json
flutter run -d chrome --dart-define-from-file=env.json       # 크롬으로 볼 때
```

내 PC 에 서버를 켜지 않고 **배포된 서버 · 웹**으로 보고 싶으면 `env.json` 의 두 값을 바꾸면 됩니다.

```json
{
  "API_URL": "https://jeju-hanbakwi-api-eta.vercel.app",
  "WEB_URL": "https://jeju-hanbakwi-web-nine.vercel.app"
}
```

APK 파일만 만들 때: `flutter build apk --debug --dart-define-from-file=env.json` → `build/app/outputs/flutter-apk/app-debug.apk`

## 설정 값 (`env.json`)

- `API_URL`: 서버(FastAPI) 주소. 에뮬레이터는 `http://10.0.2.2:8000`, 크롬은 `http://localhost:8000` (크롬에서 `10.0.2.2` 를 적어 두면 알아서 `localhost` 로 바꿉니다).
- `WEB_URL`: 웹(Next.js) 주소. **가게 사진 파일은 웹의 `public/` 에 있어서** 앱은 이 주소에서 사진을 받습니다. 웹이 꺼져 있으면 사진 자리에 분위기 색 판이 나옵니다.
- 배포본으로 시험하려면 두 값을 Vercel 주소(서버 · 웹)로 바꾸면 됩니다.

## 검사 명령

```bash
flutter analyze   # 정적 분석
flutter test      # 단위·위젯 테스트
```

## 폴더 안내 (`lib/`)

화면은 "그리기"만, 상태와 데이터 불러오기는 "컨트롤러"가 맡습니다. 웹과 짝을 맞춰 두었습니다.

| 앱 | 하는 일 | 웹의 짝 |
|---|---|---|
| `screens/places_screen.dart` | 실제 가게 목록 화면 (그리기만) | `app/page.tsx` |
| `screens/home_shell.dart` | 짙은 머리띠 + 탭(좁은 화면은 아래, 넓은 화면은 왼쪽) | `app/layout.tsx` |
| `controllers/` | 화면 상태(`ChangeNotifier`): 거르기 조건 · 불러오기 · 더 보기 · 늦게 온 응답 버리기 | `hooks/usePlaces.ts` |
| `places.dart` | 순수 함수: 쿼리 만들기 · 이어 붙이기 · 주소 줄이기 | `lib/places.ts` |
| `widgets/` | 머리 판 · 칩 줄 · 가게 카드 · 시트 · 실제 가게 카드 · 사진과 출처 · 상태 상자 | `components/shop/*` · `components/place/*` |
| `models/` | 서버 응답 모양 (Place · Photo) | `lib/places.ts` 의 type |
| `api/api_client.dart` | 서버와 통하는 **유일한 문**. 화면과 컨트롤러는 http 를 직접 부르지 않음 | `lib/api.ts` |
| `brand.dart` · `theme.dart` · `config.dart` | 문구 / 색·모서리(웹 `globals.css` 와 같은 값) / 설정 값 읽기 | `lib/brand.ts` · `globals.css` |

## 이걸 바꾸려면 어디를 고치나

| 바꾸고 싶은 것 | 고칠 곳 |
|---|---|
| 서비스 이름, 화면 문구 | `lib/brand.dart` (웹 `brand.ts` 와 함께) |
| 색 · 모서리 | `lib/theme.dart` 의 `AppColors` · `AppRadius` (웹 `globals.css` 와 같은 값으로) |
| 종류 · 지역 선택지 | `lib/places.dart` |
| 분위기 · 종류마다의 색과 아이콘 | `lib/widgets/kind_style.dart` |
| 새 서버 주소 쓰기 | ① `docs/api.md` ② `lib/models/` ③ `lib/api/api_client.dart` ④ 컨트롤러 ⑤ `test/api_client_test.dart` |
