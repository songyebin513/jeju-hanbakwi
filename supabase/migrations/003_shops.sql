-- 003_shops.sql — 소품샵 · 기념품샵 · 공방 · 책방 · 전시 미리 보기용 테이블
-- Supabase 대시보드 > SQL Editor 에서 002 다음에 실행합니다. (여러 번 실행해도 안전)
--
-- 가기 전에 "어떤 분위기인지, 무엇을 파는지"를 보여 주는 게 목적이라
-- 분위기 설명 · 파는 물건 목록 · 분위기 사진을 함께 저장합니다.
-- 파는 물건과 사진은 묶음으로 한꺼번에 읽고 쓰기 때문에 jsonb 한 칸에 둡니다(테이블을 더 나누지 않음).

create table if not exists public.shops (
  id          text primary key,                       -- 예: shop-01 (주소에 그대로 쓰기 좋게 글자로)
  name        text not null,
  category    text not null,                          -- 소품샵 · 기념품샵 · 공방 · 책방·문구 · 전시
  area        text not null,                          -- 제주시 · 애월·한림 · 구좌·성산 · 서귀포·중문
  mood        text not null,                          -- 바다 · 귤빛 · 현무암 · 오름 · 유채
  one_liner   text not null default '',
  atmosphere  text not null default '',               -- 들어서면 어떤 느낌인지
  keywords    text[] not null default '{}',           -- 분위기 낱말
  items       jsonb not null default '[]',            -- 파는 것: [{ "name": "...", "price": "..." }]
  stay        text not null default '',               -- 머무는 시간
  tip         text not null default '',
  photo       jsonb,                                  -- { src, alt, credit, license, source_url } 또는 null
  updated_at  timestamptz not null default now()
);

create index if not exists shops_category_idx on public.shops (category);

-- 다른 테이블과 같이: 웹·앱의 공개 키로는 못 읽고, 비밀 키를 가진 우리 서버만 읽습니다.
alter table public.shops enable row level security;
revoke all on public.shops from anon, authenticated;
grant  all on public.shops to service_role;
