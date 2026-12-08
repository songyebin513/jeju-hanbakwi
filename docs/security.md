# 보안 규칙 — 제주 한 바퀴

이 문서는 "기능을 더하거나 고칠 때 무엇을 지켜야 안전한지"를 정리합니다.
2026-12-08 OWASP Top 10:2025(웹) · Mobile Top 10:2024(앱) 기준 진단에서 나온 문제를 고치며 만든 규칙입니다.
고친 내용과 확인 결과는 `docs/CHECKLIST.md` 끝부분에 있습니다.

커밋하기 전에 아래 10가지를 한 번씩 확인합니다.

## 체크리스트

- [ ] **1. 비밀 값은 `api/.env` 에만 둡니다.**
  키는 코드 · 문서 · 테스트 · 커밋 메시지에 적지 않습니다. `NEXT_PUBLIC_` 변수와 `env.json` 에는 공개 키(anon)만 넣습니다.
  새 변수는 `*.example` 에 이름만 더합니다. 서명 키(`key.properties`, `*.jks`)도 git 에 올리지 않습니다.

- [ ] **2. 로그인이 필요한 주소에는 문지기를 붙입니다.**
  `Depends(get_current_user)`, 관리자 주소는 `get_admin_user`, 챗봇은 `require_consent`.
  사용자 ID 는 요청 본문 · 쿼리가 아니라 토큰에서 꺼낸 `user.id` 만 믿습니다.

- [ ] **3. 사람별 데이터 질의에는 항상 `user_id` 조건을 붙입니다.**
  `favorites`, `trips`, `chat_usage`, `user_consents` 등. 서버는 RLS 를 건너뛰는 비밀 키로 접속하므로 이 조건이 유일한 칸막이입니다.

- [ ] **4. DB 는 `repo.py` 함수로만 다룹니다.**
  값은 `.eq()` · `.ilike()` 같은 함수에 넘기고, `or_()` 처럼 글자를 이어 붙일 때는 `_quoted()` 로 감쌉니다.

- [ ] **5. 사용자가 넣는 값은 서버에서 한 번 더 검사합니다.**
  길이는 `Field(max_length=…)`, 링크는 `https://` 만 받습니다(`services/admin_places.py`).
  화면 검사(`lib/admin.ts`)는 편의용이고, 진짜 검사는 서버가 합니다. 두 규칙은 같게 맞춥니다.

- [ ] **6. 화면에 HTML 을 그대로 넣지 않습니다.**
  `dangerouslySetInnerHTML` · `innerHTML` · `eval` 을 쓰지 않습니다. 외부 링크에는 `rel="noopener noreferrer"` 를 붙입니다.

- [ ] **7. 기기에 저장하는 민감한 값은 짧게, 암호화해서 둡니다.**
  앱은 `flutter_secure_storage`(`key_store.dart`, `session_store.dart`), 웹은 `sessionStorage` 나 메모리(`hooks/useOwnKey.ts`).
  `shared_preferences` · `localStorage` 에 키나 토큰을 넣지 않습니다.

- [ ] **8. 개발용 편의 기능은 배포에서 꺼지게 만듭니다.**
  localhost CORS · `/docs` 처럼 `settings.on_vercel` 로 나눕니다(`api/config.py`).
  로컬 DB · 개발 서버 포트는 `127.0.0.1` 에만 엽니다(`dev/docker-compose.yml`). 웹 보안 헤더는 `web/next.config.ts` 에서 빼지 않습니다.

- [ ] **9. 라이브러리는 버전을 고정하고, 올릴 때 검사합니다.**
  서버는 `requirements.txt` 에 `==`, 웹 · 앱은 lock 파일(`package-lock.json`, `pubspec.lock`)을 커밋합니다.
  새 패키지는 설치 전에 이름과 이유를 먼저 정하고, 올린 뒤에는 아래 "검사 명령"과 테스트를 다시 돌립니다.

- [ ] **10. 오류 메시지는 쉬운 안내만 보여 줍니다.**
  내부 오류 내용 · 키는 응답과 로그에 넣지 않습니다(`HTTPException(detail="한국어 안내")`).
  불러오는 중 · 결과 없음 · 오류 상태를 만들고, 서버가 꺼져 있어도 화면이 죽지 않게 합니다.

## 검사 명령

| 대상 | 명령 |
|---|---|
| 서버 라이브러리 | `pip install pip-audit` 뒤 `pip-audit -r api/requirements-dev.txt` (프로젝트 `.venv` 말고 따로 만든 환경에서) |
| 웹 라이브러리 | `web` 폴더에서 `npm audit --omit=dev` |
| 앱 라이브러리 | `app/pubspec.lock` 의 패키지를 OSV(https://osv.dev, Pub) 에 조회 · `flutter pub outdated` |
| 비밀 값이 git 에 있는지 | `git ls-files` 에 `.env` · `env.json` · `key.properties` · `*.jks` 가 없어야 함 |
| 배포 서버 | `/docs` 가 404, `Origin: http://localhost:<아무 포트>` 요청에 허락 헤더가 없어야 함 |

## 아직 남은 것

- 안드로이드 업로드 키를 만들지 않았습니다(지금은 디버그 키로 서명). 출시 전에 `docs/store-release.md` 3-2.
- 앱 코드 난독화(minify)는 켜지 않았습니다. 출시할 때 고려합니다.
