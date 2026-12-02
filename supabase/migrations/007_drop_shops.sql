-- 007_drop_shops.sql — 지어낸 가게 20곳(미리 보기)의 shops 테이블 지우기
-- Supabase 대시보드 > SQL Editor 에서 실행합니다. (여러 번 실행해도 안전)
--
-- 2026-12-02: 학습용으로 지어낸 "가상의 가게" 미리 보기를 없애고, 카카오맵에서 모은 실제 가게(places)만 남기기로 했습니다.
-- 서버의 /shops 주소와 웹·앱의 미리 보기 화면도 함께 지웠습니다. 실제 가게(places)는 건드리지 않습니다.
-- 주의: 지우면 되돌릴 수 없습니다. 가게 20곳의 글은 git 기록의 supabase/seed_shops.sql 에 남아 있습니다.

drop table if exists public.shops;
