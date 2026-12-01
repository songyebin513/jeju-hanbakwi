-- all_in_one.sql — Supabase SQL Editor 에 한 번에 붙여 넣는 파일 (my-jeju 배포용)
-- 아래 5개 파일을 순서대로 이어 붙인 것입니다: 001_init → 002_image_credit → 003_shops → seed_step2 → seed_shops
-- 원본을 고치면 이 파일도 다시 만들어야 합니다. 여러 번 실행해도 안전합니다 (if not exists / on conflict).

-- ===== supabase/migrations/001_init.sql =====
-- 001_init.sql — 제주 한 바퀴 기본 테이블
-- Supabase 대시보드 > SQL Editor 에 통째로 붙여 넣고 실행합니다. (여러 번 실행해도 안전)

-- 1) 관광지 ---------------------------------------------------------------
create table if not exists public.spots (
  id          bigint generated always as identity primary key,
  source      text not null default 'sample',        -- 어디서 온 데이터인가 (sample / tourapi)
  source_id   text not null,                          -- 원본의 고유 번호
  title       text not null,
  category    text not null,                          -- 관광지 · 문화시설 · 축제 · 레포츠 · 쇼핑 · 음식점
  area        text not null,                          -- 제주시 · 서귀포시 · 동부 · 서부
  address     text not null default '',
  lat         double precision,
  lng         double precision,
  image_url   text,
  overview    text not null default '',               -- 원본 소개 글
  one_liner   text not null default '',               -- 우리가 붙인 한 줄 소개
  theme_tags  text[] not null default '{}',           -- 우리가 붙인 테마 태그
  indoor      boolean not null default false,         -- 우리가 붙인 실내/실외
  updated_at  timestamptz not null default now(),
  unique (source, source_id)                          -- 같은 원본을 다시 받아도 한 줄만 유지
);

create index if not exists spots_theme_tags_idx on public.spots using gin (theme_tags);
create index if not exists spots_area_idx on public.spots (area);

-- 2) 찜 -------------------------------------------------------------------
create table if not exists public.favorites (
  user_id     uuid   not null references auth.users (id) on delete cascade,
  spot_id     bigint not null references public.spots (id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (user_id, spot_id)                      -- 같은 곳을 두 번 찜할 수 없음
);

-- 3) 저장한 일정 ------------------------------------------------------------
create table if not exists public.trips (
  id          bigint generated always as identity primary key,
  user_id     uuid not null references auth.users (id) on delete cascade,
  title       text not null,
  itinerary   jsonb not null,
  created_at  timestamptz not null default now()
);

create index if not exists trips_user_idx on public.trips (user_id, created_at desc);

-- 4) 보안 ------------------------------------------------------------------
-- 행 단위 보안(RLS)을 켜고 정책을 하나도 만들지 않습니다.
-- => 웹·앱이 가진 공개 키(anon)로는 이 테이블을 읽을 수도 쓸 수도 없습니다.
-- => 비밀 키(service_role)를 가진 우리 서버(FastAPI)만 접근합니다.
alter table public.spots     enable row level security;
alter table public.favorites enable row level security;
alter table public.trips     enable row level security;

revoke all on public.spots, public.favorites, public.trips from anon, authenticated;
grant  all on public.spots, public.favorites, public.trips to service_role;

-- ===== supabase/migrations/002_image_credit.sql =====
-- 002_image_credit.sql — 사진 출처 칸 추가
-- Supabase 대시보드 > SQL Editor 에서 001 다음에 실행합니다. (여러 번 실행해도 안전)
--
-- 공개 라이선스(CC BY 등) 사진은 "누가 찍었고 어떤 라이선스인지"를 함께 보여 줘야 쓸 수 있습니다.
-- 그래서 사진 주소 옆에 출처를 같이 저장합니다.

alter table public.spots add column if not exists image_credit     text;  -- 예: "홍길동 · CC BY-SA 4.0"
alter table public.spots add column if not exists image_source_url text;  -- 사진 원본 설명 쪽 주소

-- ===== supabase/migrations/003_shops.sql =====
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

-- ===== supabase/seed_step2.sql =====
-- seed_step2.sql — 2일차용 임시 데이터 (관광지 12건)
-- 2일차용 임시 데이터입니다. Supabase SQL Editor 에서 001·002 다음에 실행합니다.
-- 3일차에는 데이터 가져오기 도구로 68건을 넣습니다. (같은 원본은 덮어쓰므로 그대로 실행해도 안전합니다)

insert into public.spots
  (source, source_id, title, category, area, address, lat, lng, image_url, overview, one_liner, theme_tags, indoor)
values
  ('sample', 'S001', '성산일출봉', '관광지', '동부', '제주특별자치도 서귀포시 성산읍', 33.4581, 126.9426, null, '바다 위로 솟은 분화구에 올라 일출을 보는 제주의 대표 명소입니다. 정상까지 계단길로 30분쯤 걸리며 유네스코 세계자연유산입니다.', '바다 위로 솟은 분화구에 올라 일출을 보는 제주의 대표 명소입니다.', array['바다','오름','사진']::text[], false),
  ('sample', 'S003', '만장굴', '관광지', '동부', '제주특별자치도 제주시 구좌읍', 33.5284, 126.7716, null, '용암이 흘러 만든 길이 수 킬로미터의 용암동굴입니다. 동굴 안은 일 년 내내 서늘하고 비가 와도 둘러볼 수 있습니다.', '용암이 흘러 만든 길이 수 킬로미터의 용암동굴입니다.', '{}'::text[], true),
  ('sample', 'S004', '협재해수욕장', '관광지', '서부', '제주특별자치도 제주시 한림읍', 33.394, 126.2397, null, '에메랄드빛 얕은 바다와 흰 모래, 건너편 비양도 풍경으로 사랑받는 해변입니다. 물이 얕아 아이와 놀기에도 좋습니다.', '에메랄드빛 얕은 바다와 흰 모래, 건너편 비양도 풍경으로 사랑받는 해변입니다.', array['바다','아이와']::text[], false),
  ('sample', 'S006', '천지연폭포', '관광지', '서귀포시', '제주특별자치도 서귀포시 천지동', 33.2469, 126.5544, null, '숲길을 따라 조금 걸으면 만나는 폭포입니다. 길이 평탄해 부모님과 함께 걷기 좋고 밤에도 조명이 켜집니다.', '숲길을 따라 조금 걸으면 만나는 폭포입니다.', array['숲','폭포']::text[], false),
  ('sample', 'S009', '오설록 티뮤지엄', '문화시설', '서부', '제주특별자치도 서귀포시 안덕면', 33.3059, 126.2895, null, '넓은 녹차밭 옆에 있는 차 박물관이자 카페입니다. 차 문화 전시를 보고 녹차 디저트를 맛볼 수 있습니다.', '넓은 녹차밭 옆에 있는 차 박물관이자 카페입니다.', array['박물관','카페']::text[], true),
  ('sample', 'S010', '아쿠아플라넷 제주', '문화시설', '동부', '제주특별자치도 서귀포시 성산읍', 33.4329, 126.9279, null, '대형 수조와 해양 생물 전시, 공연을 볼 수 있는 실내 아쿠아리움입니다. 비 오는 날 아이와 가기 좋은 곳으로 꼽힙니다.', '대형 수조와 해양 생물 전시, 공연을 볼 수 있는 실내 아쿠아리움입니다.', array['아이와']::text[], true),
  ('sample', 'S012', '국립제주박물관', '문화시설', '제주시', '제주특별자치도 제주시 건입동', 33.5136, 126.549, null, '선사 시대부터 근현대까지 제주의 역사와 문화를 전시하는 박물관입니다. 어린이 체험 전시실도 있습니다.', '선사 시대부터 근현대까지 제주의 역사와 문화를 전시하는 박물관입니다.', array['박물관','체험','역사','아이와']::text[], true),
  ('sample', 'S014', '사려니숲길', '관광지', '동부', '제주특별자치도 제주시 조천읍', 33.4259, 126.6373, null, '삼나무가 빽빽한 평탄한 숲길입니다. 경사가 거의 없어 천천히 걷기 좋고 안개 낀 날의 분위기가 특히 좋습니다.', '삼나무가 빽빽한 평탄한 숲길입니다.', array['숲']::text[], false),
  ('sample', 'S016', '새별오름', '관광지', '서부', '제주특별자치도 제주시 애월읍', 33.3663, 126.357, null, '가을 억새로 유명한 오름입니다. 20~30분이면 정상에 올라 제주 서쪽 들판과 바다를 내려다볼 수 있습니다.', '가을 억새로 유명한 오름입니다.', array['오름']::text[], false),
  ('sample', 'S018', '카멜리아힐', '관광지', '서부', '제주특별자치도 서귀포시 안덕면', 33.2898, 126.3704, null, '겨울 동백꽃으로 유명한 정원입니다. 계절마다 수국과 여러 꽃이 피어 사진 찍는 여행자가 많이 찾습니다.', '겨울 동백꽃으로 유명한 정원입니다.', array['사진']::text[], false),
  ('sample', 'S019', '동문재래시장', '쇼핑', '제주시', '제주특별자치도 제주시 이도일동', 33.512, 126.5283, null, '제주시에서 가장 큰 재래시장입니다. 해산물과 감귤, 야시장 먹거리를 구경하며 간단히 식사하기 좋습니다.', '제주시에서 가장 큰 재래시장입니다.', array['시장']::text[], false),
  ('sample', 'S059', '흑돼지거리', '음식점', '제주시', '제주특별자치도 제주시 건입동', 33.514, 126.527, null, '제주 흑돼지 구이 식당이 모여 있는 거리입니다. 동문시장과 가까워 시장 구경 뒤 저녁 식사 장소로 많이 찾습니다.', '제주 흑돼지 구이 식당이 모여 있는 거리입니다.', '{}'::text[], false)
on conflict (source, source_id) do update set
  title      = excluded.title,
  category   = excluded.category,
  area       = excluded.area,
  address    = excluded.address,
  lat        = excluded.lat,
  lng        = excluded.lng,
  image_url  = excluded.image_url,
  overview   = excluded.overview,
  one_liner  = excluded.one_liner,
  theme_tags = excluded.theme_tags,
  indoor     = excluded.indoor,
  updated_at = now();

-- ===== supabase/seed_shops.sql =====
-- seed_shops.sql — 소품샵 미리 보기용 임시 데이터 (가게 20곳)
-- 모두 학습용으로 지어낸 "가상의 가게"입니다. 실제 가게가 아닙니다.
-- Supabase SQL Editor 에서 003_shops.sql 다음에 실행합니다. 같은 id 는 덮어쓰므로 여러 번 실행해도 안전합니다.
-- 사진은 CC0 · 퍼블릭 도메인이고 파일은 web/public/shops/ 에 있습니다 (docs/photo-credits.md).

insert into public.shops (id, name, category, area, mood, one_liner, atmosphere, keywords, items, stay, tip, photo) values
  ('shop-01', '귤빛 상점', '소품샵', '구좌·성산', '귤빛', '귤로 만든 작은 물건을 모아 둔 노란 가게', '문을 열면 귤껍질 향 캔들 냄새가 먼저 반겨요. 창가 선반마다 귤색 소품이 줄지어 있어 가게 전체가 따뜻한 오후 햇살 같은 느낌이에요.', array['아기자기', '향긋함', '선물 고르기 좋음']::text[], '[{"name": "귤껍질 향 캔들", "price": "1만~2만 원"}, {"name": "귤 모양 키링", "price": "5천~1만 원"}, {"name": "귤밭 일러스트 엽서", "price": "2천 원 안팎"}, {"name": "귤 자수 손수건", "price": "1만 원 안팎"}]'::jsonb, '20분쯤', '작은 물건이 많아 장바구니를 들고 천천히 둘러보세요.', '{"src": "/shops/shop-01.jpg", "alt": "주황색 귤 한 알", "credit": "StockyPics", "license": "CC0", "source_url": "https://www.flickr.com/photos/135371437@N04/21481432382"}'::jsonb),
  ('shop-02', '바당 소품집', '소품샵', '애월·한림', '바다', '바다색 유리와 조개 소품이 가득한 해안가 가게', '벽 한 면이 파란 유리병으로 채워져 있어 빛이 들면 바닷속에 들어온 것 같아요. 잔잔한 파도 소리 음악이 흘러 조용히 구경하기 좋아요.', array['시원함', '조용함', '사진 찍기 좋음']::text[], '[{"name": "바다 유리 목걸이", "price": "2만~4만 원"}, {"name": "파도 무늬 컵받침", "price": "8천 원 안팎"}, {"name": "조개 모양 비누", "price": "6천 원 안팎"}, {"name": "푸른 바다 마스킹테이프", "price": "3천 원 안팎"}]'::jsonb, '15분쯤', '해 질 무렵에는 창으로 노을빛이 들어와 분위기가 더 좋아요.', '{"src": "/shops/shop-02.jpg", "alt": "손바닥 위 조개껍데기", "credit": "joncutrer", "license": "CC0", "source_url": "https://www.flickr.com/photos/47121680@N00/51852034388"}'::jsonb),
  ('shop-03', '돌담 아래 공방', '공방', '제주시', '현무암', '현무암 가루를 섞은 그릇을 굽는 작은 도예 공방', '회색 돌담과 나무 선반, 투박한 그릇이 어우러져 차분하고 묵직한 느낌이에요. 안쪽에서 물레 돌아가는 소리가 들려요.', array['차분함', '손맛', '체험 가능']::text[], '[{"name": "현무암 빛 머그잔", "price": "2만~3만 원"}, {"name": "작은 종지 세트", "price": "2만 원 안팎"}, {"name": "돌하르방 향꽂이", "price": "1만 원 안팎"}, {"name": "그릇 만들기 체험", "price": "3만~5만 원"}]'::jsonb, '체험하면 1시간 반쯤', '체험은 보통 미리 예약해야 해요. 구워진 그릇은 택배로 받는 경우가 많아요.', '{"src": "/shops/shop-03.jpg", "alt": "도예 작업장의 하얀 도자기", "credit": "Isaszas", "license": "CC0", "source_url": "https://www.flickr.com/photos/87805257@N00/27377218815"}'::jsonb),
  ('shop-04', '숨비 기념품점', '기념품샵', '구좌·성산', '바다', '해녀 이야기를 담은 기념품을 파는 가게', '해녀 사진과 테왁 모형이 걸려 있어 작은 전시관 같아요. 물건마다 짧은 설명 카드가 붙어 있어 읽으며 구경하는 재미가 있어요.', array['이야기가 있음', '가족과 함께', '제주다움']::text[], '[{"name": "해녀 인형 마그넷", "price": "5천~8천 원"}, {"name": "테왁 모양 열쇠고리", "price": "6천 원 안팎"}, {"name": "숨비소리 그림책", "price": "1만 5천 원 안팎"}, {"name": "해녀 일러스트 에코백", "price": "1만 5천~2만 원"}]'::jsonb, '20분쯤', '제주어 낱말이 적힌 카드를 함께 읽어 보면 여행이 더 재미있어요.', '{"src": "/shops/shop-04.jpg", "alt": "해녀 조각상", "credit": "Bernard Gagnon", "license": "CC0", "source_url": "https://commons.wikimedia.org/wiki/File:Statue_of_Haenyeo.jpg"}'::jsonb),
  ('shop-05', '오름 문방구', '책방·문구', '제주시', '오름', '오름과 숲을 그린 문구를 파는 초록빛 문방구', '나무 바닥과 초록 커튼, 연필 냄새가 어우러져 어릴 적 문방구에 온 것 같아요. 구석에 앉아 엽서를 쓰는 작은 책상이 있어요.', array['아늑함', '추억', '혼자 가기 좋음']::text[], '[{"name": "오름 지도 노트", "price": "8천 원 안팎"}, {"name": "숲 향 연필 세트", "price": "6천 원 안팎"}, {"name": "제주 풍경 엽서 묶음", "price": "1만 원 안팎"}, {"name": "나뭇잎 스티커", "price": "3천 원 안팎"}]'::jsonb, '30분쯤', '엽서를 써서 바로 부칠 수 있게 우표를 함께 파는지 물어보세요.', '{"src": "/shops/shop-05.jpg", "alt": "책상 위 물감과 연필", "credit": "FreePhoto.cc", "license": "CC0", "source_url": "https://www.flickr.com/photos/137455566@N08/25374799733"}'::jsonb),
  ('shop-06', '유채 들판 잡화점', '소품샵', '서귀포·중문', '유채', '봄 유채꽃처럼 밝고 산뜻한 잡화점', '노란 벽과 흰 선반이 환해서 들어서는 순간 기분이 밝아져요. 꽃 모양 소품과 말린 꽃다발이 곳곳에 놓여 있어요.', array['밝음', '산뜻함', '사진 찍기 좋음']::text[], '[{"name": "말린 유채꽃 다발", "price": "1만~2만 원"}, {"name": "꽃무늬 파우치", "price": "1만 2천 원 안팎"}, {"name": "노란 꽃 머리핀", "price": "5천 원 안팎"}, {"name": "봄 들판 엽서", "price": "2천 원 안팎"}]'::jsonb, '15분쯤', '봄에는 근처 유채꽃 길과 함께 들르면 좋아요.', '{"src": "/shops/shop-06.jpg", "alt": "노란 유채꽃 들판", "credit": "Bernard Spragg", "license": "퍼블릭 도메인", "source_url": "https://www.flickr.com/photos/88123769@N02/52387403783"}'::jsonb),
  ('shop-07', '현무암 그릇가게', '기념품샵', '서귀포·중문', '현무암', '돌하르방부터 현무암 소품까지, 제주 돌 기념품', '검은 돌 소품이 줄지어 있어 조금 묵직하지만 멋스러워요. 조명이 따뜻해 돌의 구멍 무늬가 또렷하게 보여요.', array['멋스러움', '제주다움', '부모님 선물']::text[], '[{"name": "미니 돌하르방", "price": "5천~2만 원"}, {"name": "현무암 받침 접시", "price": "1만 5천 원 안팎"}, {"name": "돌 모양 방향제", "price": "1만 원 안팎"}, {"name": "돌하르방 병따개", "price": "8천 원 안팎"}]'::jsonb, '15분쯤', '돌 소품은 무거워요. 여행 마지막 날 들르거나 택배를 이용하세요.', '{"src": "/shops/shop-07.jpg", "alt": "줄지어 선 돌하르방", "credit": "Bernard Gagnon", "license": "CC0", "source_url": "https://commons.wikimedia.org/wiki/File:Dol_Hareubangs_in_Jeju_Stone_Park_01.jpg"}'::jsonb),
  ('shop-08', '테왁 책방', '책방·문구', '애월·한림', '바다', '바다와 섬에 관한 책만 모은 작은 동네 책방', '책장 사이로 바다가 보이는 창이 있어 오래 머물고 싶어져요. 주인이 손글씨로 쓴 추천 쪽지가 책마다 꽂혀 있어요.', array['조용함', '오래 머물기', '혼자 가기 좋음']::text[], '[{"name": "제주 바다 사진집", "price": "2만~3만 원"}, {"name": "섬 여행 에세이", "price": "1만 5천 원 안팎"}, {"name": "파도 책갈피", "price": "3천 원 안팎"}, {"name": "책방 이름 도장 노트", "price": "7천 원 안팎"}]'::jsonb, '40분쯤', '책방은 조용히 둘러보는 곳이에요. 사진을 찍기 전에 물어보세요.', '{"src": "/shops/shop-08.jpg", "alt": "책장이 가득한 책방", "credit": "D Coetzee", "license": "CC0", "source_url": "https://www.flickr.com/photos/29507259@N02/5534122059"}'::jsonb),
  ('shop-09', '할망 손뜨개', '공방', '구좌·성산', '귤빛', '동네 어르신이 뜬 손뜨개 소품을 파는 공방', '알록달록한 털실 바구니가 가득해 할머니 댁 거실처럼 포근해요. 운이 좋으면 뜨개질하는 모습을 볼 수 있어요.', array['포근함', '손맛', '이야기가 있음']::text[], '[{"name": "귤 뜨개 수세미", "price": "5천 원 안팎"}, {"name": "손뜨개 컵 덮개", "price": "8천 원 안팎"}, {"name": "털실 동백꽃 브로치", "price": "1만 원 안팎"}, {"name": "뜨개 체험(작은 소품)", "price": "2만~3만 원"}]'::jsonb, '30분쯤', '손으로 만든 물건이라 같은 모양이 없어요. 마음에 들면 바로 고르세요.', '{"src": "/shops/shop-09.jpg", "alt": "알록달록한 털실 뭉치", "credit": "Bernard Spragg", "license": "CC0", "source_url": "https://www.flickr.com/photos/88123769@N02/14996784845"}'::jsonb),
  ('shop-10', '섬 우체국 엽서가게', '책방·문구', '서귀포·중문', '유채', '1년 뒤 나에게 엽서를 보내는 느린 우체통이 있는 가게', '빨간 우체통과 엽서가 벽을 가득 채워 밝고 들뜬 분위기예요. 테이블에 앉아 엽서를 쓰는 여행자가 많아요.', array['밝음', '추억', '연인·친구와 함께']::text[], '[{"name": "제주 풍경 엽서", "price": "2천 원 안팎"}, {"name": "느린 우체통 엽서 보내기", "price": "3천 원 안팎"}, {"name": "제주 지도 스탬프", "price": "1만 원 안팎"}, {"name": "엽서 보관 상자", "price": "1만 2천 원 안팎"}]'::jsonb, '30분쯤', '엽서를 쓸 시간을 넉넉히 잡고 가세요.', '{"src": "/shops/shop-10.jpg", "alt": "나무 탁자 위 펼친 책과 마른 꽃", "credit": "Image Catalog", "license": "CC0", "source_url": "https://www.flickr.com/photos/132795455@N08/19275195591"}'::jsonb),
  ('shop-11', '곶자왈 향기점', '소품샵', '애월·한림', '오름', '숲 향을 담은 향초와 디퓨저를 파는 가게', '은은한 나무 향과 초록 식물 화분이 가득해 숲속 오두막 같아요. 향을 직접 맡아 볼 수 있는 시향 테이블이 있어요.', array['향긋함', '차분함', '선물 고르기 좋음']::text[], '[{"name": "숲 향 디퓨저", "price": "2만~3만 원"}, {"name": "삼나무 향초", "price": "1만 5천 원 안팎"}, {"name": "이끼 테라리움", "price": "2만 5천 원 안팎"}, {"name": "향 샘플 세트", "price": "1만 원 안팎"}]'::jsonb, '20분쯤', '향을 여러 개 맡으면 코가 지쳐요. 서너 가지만 골라 맡아 보세요.', '{"src": "/shops/shop-11.jpg", "alt": "테라리움을 만드는 손", "credit": "Image Catalog", "license": "CC0", "source_url": "https://www.flickr.com/photos/132795455@N08/21627675674"}'::jsonb),
  ('shop-12', '한라 기념품 마당', '기념품샵', '제주시', '귤빛', '제주 대표 기념품을 한자리에서 고르는 넓은 가게', '넓은 매장에 먹거리부터 소품까지 칸칸이 정리돼 있어 고르기 편해요. 북적이지만 밝고 활기찬 분위기예요.', array['활기참', '가족과 함께', '한 번에 고르기']::text[], '[{"name": "감귤 초콜릿", "price": "5천~1만 원"}, {"name": "한라봉 모양 쿠션", "price": "1만 5천 원 안팎"}, {"name": "제주 지도 마그넷", "price": "3천 원 안팎"}, {"name": "돌하르방 볼펜", "price": "2천 원 안팎"}]'::jsonb, '30분쯤', '여러 사람에게 줄 선물을 한 번에 살 때 좋아요.', '{"src": "/shops/shop-12.jpg", "alt": "알록달록한 직물 기념품", "credit": "Alexander Sh.", "license": "퍼블릭 도메인", "source_url": "https://www.flickr.com/photos/133177961@N05/18331743772"}'::jsonb),
  ('shop-13', '돌의 시간 전시실', '전시', '제주시', '현무암', '현무암으로 만든 옛 살림살이를 모아 둔 작은 야외 전시', '맷돌, 돌확, 정주석 같은 돌 살림이 마당에 줄지어 있어 옛 제주 마을을 걷는 느낌이에요. 비 온 뒤에는 돌 빛이 더 짙어져요.', array['차분함', '제주다움', '걷기 좋음']::text[], '[{"name": "관람(야외 전시)", "price": "무료~5천 원"}, {"name": "돌 문양 엽서", "price": "2천 원 안팎"}, {"name": "현무암 미니 맷돌", "price": "1만 5천 원 안팎"}, {"name": "해설 듣기(정해진 시간)", "price": "무료"}]'::jsonb, '40분쯤', '야외라 비가 오면 미끄러워요. 운동화를 신고 가세요.', '{"src": "/shops/shop-13.jpg", "alt": "제주돌문화공원의 현무암 맷돌", "credit": "Bernard Gagnon", "license": "CC0", "source_url": "https://commons.wikimedia.org/wiki/File:Jeju_Stone_Park_03.jpg"}'::jsonb),
  ('shop-14', '작은 섬 그림방', '전시', '애월·한림', '바다', '제주에 사는 작가들의 바다 그림을 거는 동네 갤러리', '하얀 벽에 바다와 오름 그림이 띄엄띄엄 걸려 있어 조용하고 여유로워요. 나무 바닥을 걷는 발소리만 들릴 만큼 한적해요.', array['조용함', '혼자 가기 좋음', '감성']::text[], '[{"name": "관람", "price": "무료"}, {"name": "작가 그림 엽서", "price": "2천~3천 원"}, {"name": "작은 원화(액자)", "price": "10만 원부터"}, {"name": "그림 포스터", "price": "1만 5천 원 안팎"}]'::jsonb, '30분쯤', '전시가 두세 달마다 바뀌어요. 가기 전에 지금 하는 전시를 확인하세요.', '{"src": "/shops/shop-14.jpg", "alt": "그림과 조각이 걸린 작은 전시실", "credit": "exit78", "license": "CC0", "source_url": "https://www.flickr.com/photos/28826830@N00/54900879159"}'::jsonb),
  ('shop-15', '섬 공예 상설관', '전시', '서귀포·중문', '귤빛', '제주 공예품이 만들어지는 과정을 보여 주는 실내 전시관', '유리 진열장마다 갈옷, 대바구니, 옹기가 놓여 있고 만드는 영상이 함께 나와요. 밝고 넓어서 아이와 함께 보기 편해요.', array['배움', '가족과 함께', '비 오는 날']::text[], '[{"name": "관람", "price": "3천~5천 원"}, {"name": "갈옷 손수건", "price": "1만 원 안팎"}, {"name": "대나무 미니 바구니", "price": "1만 5천 원 안팎"}, {"name": "공예 체험(주말)", "price": "1만~2만 원"}]'::jsonb, '1시간쯤', '비 오는 날 실내 일정으로 넣기 좋아요.', '{"src": "/shops/shop-15.jpg", "alt": "유리 진열장이 있는 전시실", "credit": "Daderot", "license": "CC0", "source_url": "https://commons.wikimedia.org/wiki/File:Ajmera_Gallery_interior_-_Royal_Ontario_Museum_-_DSC09556.JPG"}'::jsonb),
  ('shop-16', '바람 사진관 전시', '전시', '구좌·성산', '유채', '제주의 바람과 들판을 찍은 사진만 모은 작은 사진전', '커다란 사진 속 억새와 들꽃이 흔들리는 것 같아 바람 소리가 들리는 듯해요. 창밖으로 실제 들판이 보여 사진과 겹쳐져요.', array['감성', '사진 찍기 좋음', '산뜻함']::text[], '[{"name": "관람", "price": "무료~3천 원"}, {"name": "사진 엽서 묶음", "price": "1만 원 안팎"}, {"name": "작은 사진 액자", "price": "3만 원 안팎"}, {"name": "사진집", "price": "2만 5천 원 안팎"}]'::jsonb, '30분쯤', '오후 늦게 가면 창으로 들어오는 빛이 사진과 잘 어울려요.', '{"src": "/shops/shop-16.jpg", "alt": "바닷가 언덕의 마른 들꽃", "credit": "Image Catalog", "license": "CC0", "source_url": "https://www.flickr.com/photos/132795455@N08/17981627776"}'::jsonb),
  ('shop-17', '나무결 공방', '공방', '애월·한림', '오름', '제주 삼나무로 수저와 도마를 깎는 목공방', '대패질 소리와 나무 향이 가득하고, 바닥에 나무 부스러기가 소복해요. 투박하지만 따뜻한 작업실 느낌이에요.', array['손맛', '나무 향', '체험 가능']::text[], '[{"name": "삼나무 수저 세트", "price": "2만 원 안팎"}, {"name": "작은 도마", "price": "3만 원 안팎"}, {"name": "나무 컵받침", "price": "8천 원 안팎"}, {"name": "수저 깎기 체험", "price": "3만~4만 원"}]'::jsonb, '체험하면 2시간쯤', '체험할 때는 나무 가루가 묻어도 괜찮은 옷을 입으세요.', '{"src": "/shops/shop-17.jpg", "alt": "대패와 나무 부스러기", "credit": "Image Catalog", "license": "CC0", "source_url": "https://www.flickr.com/photos/132795455@N08/19765718278"}'::jsonb),
  ('shop-18', '섬마을 손작업 상점', '소품샵', '제주시', '현무암', '제주 작가들의 그릇과 소품을 빼곡히 모은 편집 상점', '나무 선반이 천장까지 닿아 보물 찾기 하듯 구경하게 돼요. 물건마다 만든 사람 이름이 적혀 있어요.', array['구경하는 재미', '선물 고르기 좋음', '손맛']::text[], '[{"name": "작가 그릇", "price": "2만~5만 원"}, {"name": "손그림 엽서", "price": "2천 원 안팎"}, {"name": "패브릭 파우치", "price": "1만 5천 원 안팎"}, {"name": "나무 브로치", "price": "1만 원 안팎"}]'::jsonb, '30분쯤', '그릇은 깨지기 쉬워요. 포장을 꼼꼼히 해 달라고 부탁하세요.', '{"src": "/shops/shop-18.jpg", "alt": "공예품이 가득한 가게 안", "credit": "Mx. Granger", "license": "CC0", "source_url": "https://commons.wikimedia.org/wiki/File:North_Carolina_Crafts_Gallery_-_interior.jpg"}'::jsonb),
  ('shop-19', '초록 차밭 기념품점', '기념품샵', '서귀포·중문', '오름', '제주 녹차로 만든 먹거리와 소품을 파는 차밭 옆 가게', '통창 너머로 굽이진 차밭이 펼쳐져 가게 안까지 초록빛이 들어와요. 녹차 향이 은은하고 시음대가 있어요.', array['싱그러움', '부모님 선물', '시음 가능']::text[], '[{"name": "녹차 티백 세트", "price": "1만~2만 원"}, {"name": "녹차 초콜릿", "price": "8천 원 안팎"}, {"name": "찻잔 세트", "price": "3만 원 안팎"}, {"name": "녹차 향 핸드크림", "price": "1만 원 안팎"}]'::jsonb, '20분쯤', '차밭 산책과 함께 들르면 좋아요. 시음은 무료인 경우가 많아요.', '{"src": "/shops/shop-19.jpg", "alt": "굽이진 녹차밭", "credit": "ky0nch3ng", "license": "CC0", "source_url": "https://www.flickr.com/photos/148714304@N03/37099088935"}'::jsonb),
  ('shop-20', '바다유리 공방', '공방', '구좌·성산', '바다', '해변에서 주운 바다 유리로 액세서리를 만드는 공방', '창가에 파랗고 하얀 바다 유리 조각이 병마다 담겨 햇빛에 반짝여요. 작은 작업대에 앉아 하나씩 골라 만들 수 있어요.', array['반짝임', '체험 가능', '연인·친구와 함께']::text[], '[{"name": "바다 유리 목걸이 만들기", "price": "2만 5천~3만 5천 원"}, {"name": "바다 유리 귀걸이", "price": "2만 원 안팎"}, {"name": "조개 키링", "price": "8천 원 안팎"}, {"name": "바다 유리 한 줌 병", "price": "1만 원 안팎"}]'::jsonb, '체험하면 1시간쯤', '체험은 둘이 함께 예약하면 서로 다른 색을 골라 짝으로 만들 수 있어요.', '{"src": "/shops/shop-20.jpg", "alt": "바다 유리 거북이 목걸이", "credit": "brittucker", "license": "퍼블릭 도메인", "source_url": "https://www.flickr.com/photos/153990234@N07/42429154872"}'::jsonb)
on conflict (id) do update set
  name = excluded.name, category = excluded.category, area = excluded.area, mood = excluded.mood,
  one_liner = excluded.one_liner, atmosphere = excluded.atmosphere, keywords = excluded.keywords,
  items = excluded.items, stay = excluded.stay, tip = excluded.tip, photo = excluded.photo,
  updated_at = now();

