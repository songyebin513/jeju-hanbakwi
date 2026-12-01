-- 005_place_photos.sql — 실제 가게(places)에 공개 사진 칸 더하기
-- Supabase 대시보드 > SQL Editor 에서 004 다음에 실행합니다. (여러 번 실행해도 안전)
--
-- 카카오맵 사진은 올린 사람에게 저작권이 있어 쓰지 않습니다.
-- 위키미디어 공용 등에서 자유 이용 라이선스를 한 장씩 확인한 사진만 넣고, 없는 곳은 null 로 둡니다.
-- 모양은 shops.photo 와 같습니다: { src, alt, credit, license, source_url }

alter table public.places add column if not exists photo jsonb;
