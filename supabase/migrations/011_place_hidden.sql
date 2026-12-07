-- 011_place_hidden.sql — 가게 "숨김" 칸 (관리자가 가게를 지우는 대신 숨깁니다)
-- Supabase 대시보드 > SQL Editor 에서 010 다음에 실행합니다. (여러 번 실행해도 안전)
--
-- 진짜로 지우지 않고 hidden = true 로 바꿉니다. 숨긴 가게는 공개 목록 · 상세 · 지역 지도 · 근처 찾기 · 챗봇에서 빠지고,
-- 관리자 화면에는 "숨김" 표시와 함께 남아 언제든 다시 보이게 할 수 있습니다.
-- 서버(api)가 새 칸을 읽으므로, 이 SQL 을 먼저 실행한 뒤 서버를 새로 켜세요.

alter table public.places add column if not exists hidden boolean not null default false;
