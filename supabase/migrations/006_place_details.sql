-- 006_place_details.sql — 실제 가게(places)에 "분위기 · 파는 것 · 가격" 요약 칸 더하기
-- Supabase 대시보드 > SQL Editor 에서 005 다음에 실행합니다. (여러 번 실행해도 안전)
--
-- 실제 가게라 지어내지 않습니다. 웹 자료(공식 사이트·관광정보·기사·블로그)를 직접 읽고 요약한 곳만 넣고,
-- 출처 링크와 확인한 날짜를 함께 둡니다. 자료가 없는 곳은 null 입니다. (research/place_details.json)
-- 모양: { one_liner, atmosphere, items: [{name, price}], stay, tip, note, checked_at, sources: [{title, url, date}] }

alter table public.places add column if not exists details jsonb;
