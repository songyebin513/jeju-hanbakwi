# 인수인계 — 제주 한 바퀴 (my-jeju 브랜치)

작성: 2026-12-09 · 상세 기록은 [`CHECKLIST.md`](CHECKLIST.md), 규칙은 루트 `AGENTS.md`.

## 지금 상태

- 브랜치 `my-jeju`, 작업 폴더 깨끗함(미커밋 없음), 원격과 같음.
- 서버(`api/`)·웹(`web/`) 모두 2026-12-09 Vercel 운영 배포 완료.
  - 서버 https://jeju-hanbakwi-api-eta.vercel.app · 웹 https://jeju-hanbakwi-web-nine.vercel.app
- 가게 549곳, 사진 있는 곳 51곳(TourAPI 48 + 직접 3). 출처·제외 사유는 `docs/photo-credits.md`.
- 12/8~12/9 한 일: 보안 진단 9건 수정, 관리자 사진 올리기·빼기(서버+웹), 로그아웃 때 본인 키 삭제, 처리방침 문구 정리, 사진 33→51곳, 발표 PPT(12쪽, pptx·pdf)와 영상 2개(시연 `jeju-edit-demo-ko.mp4`, 발표 `jeju-edit-talk-ko.mp4`).

## 아직 못 한 것 (⏳)

1. 배포 사이트에서 관리자 로그인 뒤 사진 올리기·빼기, 챗봇 로그아웃 버튼 직접 확인 (로그인 필요).
2. 예약 작업 `jeju-deploy-photos-morning` — 일이 이미 끝났으니 멈추거나 지워도 됨.
3. 노션 페이지 만들기 (`portfolio/README.md` 를 붙여 넣으면 됨).
4. 구글 OAuth·Vercel 자동 배포(GitHub 연결)는 사람이 설정해야 함.
5. 영상·PPT는 끝까지 재생/쪽별 눈 확인을 하지 않음.
6. `tools/sync_spots.py`(TourAPI 로 목록 받기)는 만들지 않음. 나머지 가게 약 500곳 사진 검색도 미실행(`research/search_tourapi_photos.py`).

## 이어서 할 때

- 배포는 커밋 약 10번에 1번만, 올리기 전 사용자에게 물음. 최종 배포는 사용자가 요청할 때만. 무료 플랜 하루 배포 한도(100회)에 걸린 적 있음.
- 검사: 서버 `pytest` / 웹 `npm run lint` · `npx tsc --noEmit` · `npm test` · `npm run build` / 앱 `flutter analyze` · `flutter test`.
- 비밀 키는 `api/.env` 에만. 문구·주석·커밋 메시지는 한국어.
- 확인하지 않은 것은 ⏳, 확인한 것만 ✅ 로 `CHECKLIST.md` 에 적음.
