-- 004_places.sql — 실제 가게 목록 (소품샵 · 기념품샵 · 공방 · 전시)
-- Supabase 대시보드 > SQL Editor 에서 003 다음에 실행합니다. (여러 번 실행해도 안전)
--
-- shops(지어낸 20곳, 분위기 설명까지)와 달리, 카카오맵에서 모은 실제 장소의 이름·분류·주소만 둡니다.
-- 별점·리뷰 수는 금방 낡고 카카오맵의 정보라 저장하지 않고, kakao_url 로 카카오맵에서 보게 합니다.

create table if not exists public.places (
  id              text primary key,             -- 카카오맵 장소 번호 (예: 1185434720)
  name            text not null,
  category        text not null,                -- 소품샵 · 기념품샵 · 공방 · 전시
  area            text not null,                -- 읍·면 단위 (예: 제주시 애월읍, 제주시 시내)
  kakao_category  text not null default '',     -- 카카오맵 업종 그대로 (예: 인테리어장식판매)
  address         text not null default '',
  kakao_url       text not null default '',
  updated_at      timestamptz not null default now()
);

-- 화면에서 분류·지역으로 자주 거르므로 색인을 둡니다.
create index if not exists places_category_area_idx on public.places (category, area);

-- 다른 테이블과 같이: 웹·앱의 공개 키로는 못 읽고, 비밀 키를 가진 우리 서버만 읽습니다.
alter table public.places enable row level security;
revoke all on public.places from anon, authenticated;
grant  all on public.places to service_role;
