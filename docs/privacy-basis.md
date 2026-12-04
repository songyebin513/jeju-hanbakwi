# 개인정보 문서의 근거

> **법률 검토 전 초안입니다.** 법률 자문이 아닙니다. 실제로 운영하기 전에 전문가의 검토를 받으세요.

처리방침 · 동의서(`web/src/lib/legal.ts`, `app/lib/legal.dart`)에 적은 항목이 어디서 나왔는지 코드로 확인한 표입니다. 문서를 고칠 때는 이 표와 코드를 먼저 맞춥니다.

## 실제로 받는 것

| 항목 | 근거 | 어디에 |
|---|---|---|
| 이메일 · 사용자 번호(UUID) | `api/auth.py` 가 Supabase `/auth/v1/user` 응답에서 `id` · `email` 만 읽음 (`schemas.User`) | Supabase 인증(`auth.users`) |
| 챗봇 사용 기록 (사용자 번호 · 무료 여부 · 시각) | `supabase/migrations/009_chat_usage.sql`, `repo.add_chat_usage` | `chat_usage` |
| 동의 기록 (문서 버전 · 시각 · 선택 동의) | `supabase/migrations/010_user_consents.sql`, `services/consent.py` | `user_consents` |
| 챗봇 질문 · 답 | 서버에 저장하는 코드 없음 (`docs/api.md` POST /chat: "서버는 대화를 저장하지 않습니다") | 저장 안 함. Gemini 로 전송 |
| 내 위치 | 저장 · 기록 안 함, Gemini 에도 좌표 대신 거리만 (`docs/api.md`) | 저장 안 함 |
| 내 Gemini 키 | 웹 `useOwnKey`(브라우저 저장), 앱 `key_store.dart`(기기 저장). 서버는 요청에만 쓰고 저장 안 함 (`services/chat_quota.py`) | 이용자 기기 |

## 있지만 쓰지 않는 것 · 아직 없는 것

- `favorites` · `trips` 테이블은 `001_init.sql` 에 있지만, 이를 다루는 서버 주소(`/me/favorites`, `/me/trips`)는 현재 코드에 없습니다(`docs/api.md` 에만 적혀 있음). 그래서 처리방침에는 넣지 않았습니다. 이 기능을 켜면 문서에 항목을 더하고 버전을 올려야 합니다.
- 구글 로그인 때 Supabase 가 이름 · 프로필 사진을 받아 보관할 수 있습니다(구글 기본 범위). 우리 코드는 읽지 않지만 보관은 Supabase 가 하므로 문서에 적었습니다.
- 삭제: 모든 테이블이 `auth.users(id) on delete cascade` 라서 계정을 지우면 함께 지워집니다. 웹 · 앱의 "계정 삭제" 버튼(`DELETE /me`)으로 직접 지울 수 있고, 문의로도 받습니다.
- 선택 동의("새 소식 안내")는 **보내는 기능이 아직 없습니다.** 선택 동의 칸을 보여 주기 위한 자리이니, 필요 없으면 `CONSENT_ITEMS` 에서 지우고 버전을 올립니다.

## 정해 주셔야 하는 값 (자리표시자)

`PLACEHOLDER`(`legal.ts` / `legal.dart`)에 대괄호로 남겨 두었습니다. 추측해서 채우지 않았습니다.

- 운영자 이름, 개인정보 보호책임자 이름 · 연락처, 문의 이메일, 시행일
- Supabase 프로젝트 지역, 배포(Vercel) 지역
- 법률 검토에서 확인할 것: 법정 보관 의무 유무, 만 14세 미만 처리, Gemini 입력이 Google 의 서비스 개선에 쓰이는지(요금 구분별), 국외 이전 고지 방식

## 버전을 올리는 방법

문서를 고치면 세 곳의 같은 값을 함께 올립니다: `api/services/consent.py` 의 `CONSENT_VERSION`, `web/src/lib/legal.ts` 의 `LEGAL_VERSION`, `app/lib/legal.dart` 의 `legalVersion`. 서버는 다른 버전의 저장 요청을 409 로 거절하고, 이미 동의한 사람은 다음 로그인 때 다시 동의 화면을 봅니다.
