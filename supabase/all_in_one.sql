-- all_in_one.sql — Supabase SQL Editor 에 한 번에 붙여 넣는 파일 (my-jeju 배포용)
-- 아래 9개 파일을 순서대로 이어 붙인 것입니다: 001_init → 002_image_credit → 003_shops → seed_step2 → seed_shops → 004_places → 005_place_photos → 006_place_details → seed_places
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

-- ===== supabase/migrations/004_places.sql =====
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

-- ===== supabase/migrations/005_place_photos.sql =====
-- 005_place_photos.sql — 실제 가게(places)에 공개 사진 칸 더하기
-- Supabase 대시보드 > SQL Editor 에서 004 다음에 실행합니다. (여러 번 실행해도 안전)
--
-- 카카오맵 사진은 올린 사람에게 저작권이 있어 쓰지 않습니다.
-- 위키미디어 공용 등에서 자유 이용 라이선스를 한 장씩 확인한 사진만 넣고, 없는 곳은 null 로 둡니다.
-- 모양은 shops.photo 와 같습니다: { src, alt, credit, license, source_url }

alter table public.places add column if not exists photo jsonb;

-- ===== supabase/migrations/006_place_details.sql =====
-- 006_place_details.sql — 실제 가게(places)에 "분위기 · 파는 것 · 가격" 요약 칸 더하기
-- Supabase 대시보드 > SQL Editor 에서 005 다음에 실행합니다. (여러 번 실행해도 안전)
--
-- 실제 가게라 지어내지 않습니다. 웹 자료(공식 사이트·관광정보·기사·블로그)를 직접 읽고 요약한 곳만 넣고,
-- 출처 링크와 확인한 날짜를 함께 둡니다. 자료가 없는 곳은 null 입니다. (research/place_details.json)
-- 모양: { one_liner, atmosphere, items: [{name, price}], stay, tip, note, checked_at, sources: [{title, url, date}] }

alter table public.places add column if not exists details jsonb;

-- ===== supabase/seed_places.sql =====
-- seed_places.sql — 실제 가게 549곳 (카카오맵, 2026-12-01 수집)
-- research/build_places.py 가 research/kakao_raw.txt 로 만든 파일입니다. 손으로 고치지 마세요.
-- Supabase SQL Editor 에서 004_places.sql · 005_place_photos.sql · 006_place_details.sql 다음에 실행합니다. 같은 id 는 덮어쓰므로 여러 번 실행해도 안전합니다.
-- 공개 사진(photo)이 있는 곳: 3곳 (research/place_photos.json, 출처는 docs/photo-credits.md)
-- 분위기·파는 것·가격 요약(details)이 있는 곳: 17곳 (research/place_details.json, 가게마다 출처 포함)

insert into public.places (id, name, category, area, kakao_category, address, kakao_url, photo, details) values
  ('195989984', '데이지비즈', '소품샵', '서귀포시 남원읍', '패션잡화점', '제주특별자치도 서귀포시 남원읍 남한로21번길 54', 'https://place.map.kakao.com/195989984', null, null),
  ('89248046', '주주스튜디오 제주', '소품샵', '서귀포시 대정읍', '디자인문구', '제주특별자치도 서귀포시 대정읍 하모중앙로 19 1층', 'https://place.map.kakao.com/89248046', null, null),
  ('1308912669', '너플', '소품샵', '서귀포시 대정읍', '인테리어장식판매', '제주특별자치도 서귀포시 대정읍 서삼중로 100', 'https://place.map.kakao.com/1308912669', null, null),
  ('1142643748', '봉그레이가파도소품점', '소품샵', '서귀포시 대정읍', '인테리어장식판매', '제주특별자치도 서귀포시 대정읍 가파로67번길 15', 'https://place.map.kakao.com/1142643748', null, null),
  ('771975662', '앤더스제주', '소품샵', '서귀포시 대정읍', '인테리어장식판매', '제주특별자치도 서귀포시 대정읍 서삼중로 100 1층', 'https://place.map.kakao.com/771975662', null, null),
  ('1065438405', '보게또', '소품샵', '서귀포시 성산읍', '인테리어장식판매', '제주특별자치도 서귀포시 성산읍 일주동로 5117-1', 'https://place.map.kakao.com/1065438405', null, null),
  ('896863042', '누키집', '소품샵', '서귀포시 성산읍', '인테리어장식판매', '제주특별자치도 서귀포시 성산읍 중산간동로 3242 1층', 'https://place.map.kakao.com/896863042', null, null),
  ('1913987293', '삼춘네점빵', '소품샵', '서귀포시 성산읍', '인테리어장식판매', '제주특별자치도 서귀포시 성산읍 일주동로 3968 아트빌리지', 'https://place.map.kakao.com/1913987293', null, null),
  ('1178939034', '취다선', '소품샵', '서귀포시 성산읍', '골동품', '제주특별자치도 서귀포시 성산읍 해맞이해안로 2688', 'https://place.map.kakao.com/1178939034', null, null),
  ('1818657562', '제스토리', '소품샵', '서귀포시 시내', '인테리어장식판매', '제주특별자치도 서귀포시 막숙포로 60', 'https://place.map.kakao.com/1818657562', null, '{"one_liner": "범섬이 보이는 법환포구의 2층 감성 소품샵", "atmosphere": "법환포구 앞 1·2층 매장으로, 2층에서는 범섬과 바다가 내다보입니다. 제주 작가 300여 명의 소품이 모여 있어 서귀포에서 큰 규모의 소품샵으로 소개됩니다.", "items": [{"name": "키링·엽서·인형", "price": ""}, {"name": "방향제·캔들", "price": ""}, {"name": "도자기·뜨개 소품", "price": ""}, {"name": "버려진 해녀복을 재활용한 한정 소품", "price": ""}, {"name": "제주 가공식품", "price": ""}], "stay": "", "tip": "매일 09:00~21:00 연중무휴, 주차 가능하며 10만 원 이상 사면 무료 택배가 됩니다.", "note": "", "checked_at": "2026-12-01", "sources": [{"title": "제스토리 (한국관광공사 데이터 기반 관광정보)", "url": "https://www.ktriptips.com/kor/shopping/2859034", "date": "2026-11"}]}'::jsonb),
  ('729619128', '만달', '소품샵', '서귀포시 시내', '인테리어장식판매', '제주특별자치도 서귀포시 일주서로 710 1층', 'https://place.map.kakao.com/729619128', null, null),
  ('1795461597', '소랑아시', '소품샵', '서귀포시 시내', '패션잡화점', '제주특별자치도 서귀포시 중문관광로 27 1층', 'https://place.map.kakao.com/1795461597', null, null),
  ('1561926745', '알로하제주', '소품샵', '서귀포시 시내', '패션잡화점', '제주특별자치도 서귀포시 중문관광로 192 1층', 'https://place.map.kakao.com/1561926745', null, null),
  ('447599254', '오월에제주', '소품샵', '서귀포시 시내', '인테리어장식판매', '제주특별자치도 서귀포시 대포로 77 1층', 'https://place.map.kakao.com/447599254', null, null),
  ('475918895', '담길', '소품샵', '서귀포시 시내', '패션잡화점', '제주특별자치도 서귀포시 일주서로 1101', 'https://place.map.kakao.com/475918895', null, null),
  ('403305475', '끈 KKEUN', '소품샵', '서귀포시 시내', '인테리어장식판매', '제주특별자치도 서귀포시 명동로 26-1 1층', 'https://place.map.kakao.com/403305475', null, null),
  ('1417079082', '제주소울', '소품샵', '서귀포시 시내', '의류소품', '제주특별자치도 서귀포시 이어도로 872 2층 201호', 'https://place.map.kakao.com/1417079082', null, null),
  ('2128776949', '뜻밖의발견', '소품샵', '서귀포시 시내', '인테리어장식판매', '제주특별자치도 서귀포시 신서로122번길 38 1층', 'https://place.map.kakao.com/2128776949', null, null),
  ('301044448', '세컨드뮤지오', '소품샵', '서귀포시 시내', '인테리어장식판매', '제주특별자치도 서귀포시 흙담솔로 119 1층', 'https://place.map.kakao.com/301044448', null, null),
  ('221000481', '오도소품샵', '소품샵', '서귀포시 시내', '인테리어장식판매', '제주특별자치도 서귀포시 문부로 8', 'https://place.map.kakao.com/221000481', null, null),
  ('1294447721', '비비스튜디오', '소품샵', '서귀포시 시내', '인테리어장식판매', '제주특별자치도 서귀포시 이어도로 882', 'https://place.map.kakao.com/1294447721', null, null),
  ('1224409159', '메이비웨이비', '소품샵', '서귀포시 시내', '인테리어장식판매', '제주특별자치도 서귀포시 월평로 31-2', 'https://place.map.kakao.com/1224409159', null, null),
  ('461196053', '모모핑쿠 소품샵', '소품샵', '서귀포시 시내', '인테리어장식판매', '제주특별자치도 서귀포시 중앙로 38 2층', 'https://place.map.kakao.com/461196053', null, null),
  ('1943337578', '아이랜드', '소품샵', '서귀포시 시내', '인테리어장식판매', '제주특별자치도 서귀포시 중앙로54번길 35 1층 4호', 'https://place.map.kakao.com/1943337578', null, null),
  ('1217757032', '다즈랜드', '소품샵', '서귀포시 시내', '문구,사무용품', '제주특별자치도 서귀포시 신서로32번길 5-14 1층', 'https://place.map.kakao.com/1217757032', null, null),
  ('736260029', '소품여행', '소품샵', '서귀포시 시내', '인테리어장식판매', '제주특별자치도 서귀포시 이중섭로 23 1층', 'https://place.map.kakao.com/736260029', null, null),
  ('869573117', '오브제', '소품샵', '서귀포시 시내', '인테리어장식판매', '제주특별자치도 서귀포시 동홍로 145', 'https://place.map.kakao.com/869573117', null, null),
  ('1503875876', '새라빈티지', '소품샵', '서귀포시 시내', '인테리어장식판매', '제주특별자치도 서귀포시 이중섭로 5-2', 'https://place.map.kakao.com/1503875876', null, null),
  ('1663487589', '중섭문화공방', '소품샵', '서귀포시 시내', '인테리어장식판매', '제주특별자치도 서귀포시 이중섭로 26 에이호', 'https://place.map.kakao.com/1663487589', null, null),
  ('2111509856', '앤틱스튜디오', '소품샵', '서귀포시 시내', '인테리어장식판매', '제주특별자치도 서귀포시 법환상로 20', 'https://place.map.kakao.com/2111509856', null, null),
  ('751729480', '르데', '소품샵', '서귀포시 안덕면', '인테리어장식판매', '제주특별자치도 서귀포시 안덕면 사계신항로 18 산방뷰프라자 4층', 'https://place.map.kakao.com/751729480', null, null),
  ('1890073979', '시키 사계점', '소품샵', '서귀포시 안덕면', '인테리어장식판매', '제주특별자치도 서귀포시 안덕면 사계남로 25 1층', 'https://place.map.kakao.com/1890073979', null, null),
  ('1535360644', '산잔수잔', '소품샵', '서귀포시 안덕면', '인테리어장식판매', '제주특별자치도 서귀포시 안덕면 사계중앙로 18 1층', 'https://place.map.kakao.com/1535360644', null, null),
  ('1694622007', '소품샵키트', '소품샵', '서귀포시 안덕면', '인테리어장식판매', '제주특별자치도 서귀포시 안덕면 사계남로216번길 24-62', 'https://place.map.kakao.com/1694622007', null, null),
  ('1077041956', '1월구름', '소품샵', '서귀포시 안덕면', '인테리어장식판매', '제주특별자치도 서귀포시 안덕면 화순로 139 1층', 'https://place.map.kakao.com/1077041956', null, null),
  ('1678468342', '기봉이잡화점', '소품샵', '서귀포시 안덕면', '인테리어장식판매', '제주특별자치도 서귀포시 안덕면 덕수서로 60 1층', 'https://place.map.kakao.com/1678468342', null, null),
  ('444257799', '소품샵 뮤트(MEUT)', '소품샵', '서귀포시 안덕면', '인테리어장식판매', '제주특별자치도 서귀포시 안덕면 사계북로 52 1층', 'https://place.map.kakao.com/444257799', null, null),
  ('686299746', '제주소품샵 사계정거장', '소품샵', '서귀포시 안덕면', '인테리어장식판매', '제주특별자치도 서귀포시 안덕면 사계남로 202 1층', 'https://place.map.kakao.com/686299746', null, null),
  ('1591812165', '시간여행자의집', '소품샵', '서귀포시 안덕면', '인테리어장식판매', '제주특별자치도 서귀포시 안덕면 평화로 654', 'https://place.map.kakao.com/1591812165', null, null),
  ('1643734559', '고양이있어요', '소품샵', '서귀포시 안덕면', '인테리어장식판매', '제주특별자치도 서귀포시 안덕면 사계북로 192 몬트마레 1층 109호', 'https://place.map.kakao.com/1643734559', null, null),
  ('320032265', '젤리펀치', '소품샵', '서귀포시 안덕면', '인테리어장식판매', '제주특별자치도 서귀포시 안덕면 산방로 358 1층', 'https://place.map.kakao.com/320032265', null, null),
  ('1210935625', '섬반지', '소품샵', '서귀포시 안덕면', '액세서리', '제주특별자치도 서귀포시 안덕면 산방로 366 1층', 'https://place.map.kakao.com/1210935625', null, null),
  ('1634410952', '오모크', '소품샵', '서귀포시 안덕면', '인테리어장식판매', '제주특별자치도 서귀포시 안덕면 화순로 140-1 1층', 'https://place.map.kakao.com/1634410952', null, null),
  ('2053020147', '그런마인드', '소품샵', '서귀포시 안덕면', '인테리어장식판매', '제주특별자치도 서귀포시 안덕면 산방로 380', 'https://place.map.kakao.com/2053020147', null, null),
  ('1315394446', '이목', '소품샵', '서귀포시 안덕면', '인테리어장식판매', '제주특별자치도 서귀포시 안덕면 산방로 365 1층', 'https://place.map.kakao.com/1315394446', null, null),
  ('1565652508', '냠이와잡화점', '소품샵', '서귀포시 안덕면', '인테리어장식판매', '제주특별자치도 서귀포시 안덕면 산방로 382 1층', 'https://place.map.kakao.com/1565652508', null, null),
  ('1598497849', '산타스토어', '소품샵', '서귀포시 안덕면', '인테리어장식판매', '제주특별자치도 서귀포시 안덕면 평화로 654', 'https://place.map.kakao.com/1598497849', null, null),
  ('731144813', '노마르상점', '소품샵', '서귀포시 안덕면', '인테리어장식판매', '제주특별자치도 서귀포시 안덕면 창천중앙로 62', 'https://place.map.kakao.com/731144813', null, null),
  ('1346149544', '토모스튜디오', '소품샵', '서귀포시 안덕면', '인테리어장식판매', '제주특별자치도 서귀포시 안덕면 산록남로 684 2층', 'https://place.map.kakao.com/1346149544', null, null),
  ('2055255451', '낭만해녀', '소품샵', '서귀포시 안덕면', '패션잡화점', '제주특별자치도 서귀포시 안덕면 난드르로 49-50', 'https://place.map.kakao.com/2055255451', null, null),
  ('1757563065', '엘리네잡화점', '소품샵', '서귀포시 표선면', '주방용품', '제주특별자치도 서귀포시 표선면 토산중앙로 10-1 1층', 'https://place.map.kakao.com/1757563065', null, null),
  ('1043469750', '도토리숲 제주점', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 대천서길 16 1층', 'https://place.map.kakao.com/1043469750', null, '{"one_liner": "토토로 등 지브리 캐릭터 굿즈를 파는 공식 매장", "atmosphere": "송당리 ''동쪽송당 동화마을'' 안에 문을 연 스튜디오 지브리 캐릭터 상품 매장입니다. 토토로 포토존이 있어 애니메이션 속에 들어온 듯한 느낌을 주도록 꾸몄다고 합니다.", "items": [{"name": "스튜디오 지브리 작품 캐릭터 굿즈 (토토로 등)", "price": ""}, {"name": "제주 한정 상품 (10여 종 이상)", "price": ""}], "stay": "", "tip": "", "note": "2024-03 개장 기사 하나뿐. 기사의 ''송당 동화마을''과 카카오맵 주소(구좌읍 대천서길 16)가 같은 곳인지 확인 못 함", "checked_at": "2026-12-01", "sources": [{"title": "도토리숲·코리코카페 개장 기사 (다음 뉴스)", "url": "https://v.daum.net/v/20240302141430166?f=p", "date": "2024-03"}]}'::jsonb),
  ('306324529', '오브젝트 제주점', '소품샵', '제주시 구좌읍', '디자인문구', '제주특별자치도 제주시 구좌읍 동복로 87', 'https://place.map.kakao.com/306324529', null, '{"one_liner": "신진 작가 소품과 디자인 문구를 고르는 편집숍", "atmosphere": "물건의 가치와 만든 이의 정성을 존중한다는 디자인 셀렉트 브랜드의 제주 매장으로, 신진 작가의 액세서리·디자인 문구를 골라 모아 둔 곳으로 소개됩니다. 매장 내부 분위기에 대한 구체적 묘사는 찾지 못했습니다.", "items": [{"name": "신진 작가 오리지널 액세서리", "price": ""}, {"name": "디자인 문구", "price": ""}, {"name": "도자기·목공예 등 공예품", "price": ""}], "stay": "", "tip": "매일 10:00~18:00 영업, 주차 가능하지만 화장실은 없고, 외국인 택스리펀드 매장으로 등록되어 있습니다.", "note": "", "checked_at": "2026-12-01", "sources": [{"title": "Object Jeju Branch [Tax Refund Shop] (한국관광공사 데이터 기반)", "url": "https://www.ktriptips.com/eng/shopping/4031908", "date": "2026-03"}]}'::jsonb),
  ('786266803', '파앤이스트', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 중산간동로 2269', 'https://place.map.kakao.com/786266803', null, null),
  ('1650516853', '근자C가게', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 종달로1길 48-6', 'https://place.map.kakao.com/1650516853', null, null),
  ('1754063188', '달리센트', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 종달리 1991', 'https://place.map.kakao.com/1754063188', null, null),
  ('857051390', '산토 송당점', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 중산간동로 2266 1층', 'https://place.map.kakao.com/857051390', null, null),
  ('1938104550', '제주소품샵 큰손상회', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 행원로1길 26-2', 'https://place.map.kakao.com/1938104550', null, null),
  ('2113581656', '서랍', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 김녕로 93 1층', 'https://place.map.kakao.com/2113581656', null, null),
  ('385071510', '세화소품관', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 해맞이해안로 1422-3 1층', 'https://place.map.kakao.com/385071510', null, null),
  ('27339709', '아코제주', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 중산간동로 2263', 'https://place.map.kakao.com/27339709', null, null),
  ('260187043', '분실물보관소', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 세화7길 32', 'https://place.map.kakao.com/260187043', null, null),
  ('204523486', '잼있는집', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 종달로5길 31 1층', 'https://place.map.kakao.com/204523486', null, null),
  ('1033632925', '워너비제주', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 행원로9길 8-1', 'https://place.map.kakao.com/1033632925', null, null),
  ('1748444292', '혜리스마스', '소품샵', '제주시 구좌읍', '패션잡화점', '제주특별자치도 제주시 구좌읍 구좌로 51-1', 'https://place.map.kakao.com/1748444292', null, null),
  ('826308883', '제주냥이 스튜디오', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 월정5길 56 노란집', 'https://place.map.kakao.com/826308883', null, null),
  ('1935482296', '디어브리즈', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 월정3길 42 1층', 'https://place.map.kakao.com/1935482296', null, null),
  ('524552521', '김녕소품샵', '소품샵', '제주시 구좌읍', '패션잡화점', '제주특별자치도 제주시 구좌읍 김녕로 134', 'https://place.map.kakao.com/524552521', null, null),
  ('1139761667', '종달리한켠', '소품샵', '제주시 구좌읍', '패션잡화점', '제주특별자치도 제주시 구좌읍 종달로5길 37 1층', 'https://place.map.kakao.com/1139761667', null, null),
  ('1229956641', '바구니', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 김녕로 151', 'https://place.map.kakao.com/1229956641', null, null),
  ('1641353312', '다품종소량생산', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 중산간동로 2272 1층', 'https://place.map.kakao.com/1641353312', null, null),
  ('1725916819', '해덜상점', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 월덕로 549 1층', 'https://place.map.kakao.com/1725916819', null, null),
  ('1731751503', '에피파니', '소품샵', '제주시 구좌읍', '액세서리', '제주특별자치도 제주시 구좌읍 종달로1길 102', 'https://place.map.kakao.com/1731751503', null, null),
  ('924569910', '제주사라', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 월정1길 61 1층', 'https://place.map.kakao.com/924569910', null, null),
  ('842304556', '제주먼지', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 월정3길 38 1층', 'https://place.map.kakao.com/842304556', null, null),
  ('128776357', '소소한상상점', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 평대9길 37-3 1층', 'https://place.map.kakao.com/128776357', null, null),
  ('1024564931', '엉또그림 그리고 가게', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 한동로 119 2동', 'https://place.map.kakao.com/1024564931', null, null),
  ('745883093', '세화인', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 세화3길 27-2 1층', 'https://place.map.kakao.com/745883093', null, null),
  ('1392215971', '시간의무늬', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 한동북1길 19', 'https://place.map.kakao.com/1392215971', null, null),
  ('826593428', '데이즈앤웨이즈 코너숍', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 송당5길 7-1', 'https://place.map.kakao.com/826593428', null, null),
  ('1923555262', '평대바다상점', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 세평항로 45', 'https://place.map.kakao.com/1923555262', null, null),
  ('1366488147', '일월목주', '소품샵', '제주시 구좌읍', '인테리어장식판매', '제주특별자치도 제주시 구좌읍 세종로 45', 'https://place.map.kakao.com/1366488147', null, null),
  ('1732945717', '오가닉제주공방', '소품샵', '제주시 구좌읍', '생활용품점', '제주특별자치도 제주시 구좌읍 한동로4길 3-1', 'https://place.map.kakao.com/1732945717', null, null),
  ('1192647824', '바이즘', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 광양1길 28 1층', 'https://place.map.kakao.com/1192647824', null, null),
  ('144933835', '모이소', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 신광로8길 14 2층', 'https://place.map.kakao.com/144933835', null, '{"one_liner": "제주 풍경과 이야기를 담은 로컬 작가 기념품 가게", "atmosphere": "제주의 따뜻한 감성과 지역 작가들의 정성을 담은 기념품 가게로 소개됩니다. 매장 내부 모습에 대한 구체적 묘사는 찾지 못했습니다.", "items": [{"name": "제주 풍경·이야기를 담은 기념품", "price": ""}, {"name": "지역 작가 소품", "price": ""}], "stay": "", "tip": "매일 10:00~20:00 영업, 설·추석 연휴 휴무이며 외국인 택스리펀드 매장으로 등록되어 있습니다.", "note": "", "checked_at": "2026-12-01", "sources": [{"title": "Moiso [Tax Refund Shop] (한국관광공사 데이터 기반)", "url": "https://www.ktriptips.com/eng/shopping/4054339", "date": "2026-04"}]}'::jsonb),
  ('1547854969', '무드제주', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 남성로 89 2층', 'https://place.map.kakao.com/1547854969', null, null),
  ('1175638899', '메르시제주소품샵', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 용두암길 20', 'https://place.map.kakao.com/1175638899', null, null),
  ('1185434720', '섬조각', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 중앙로7길 25 1층', 'https://place.map.kakao.com/1185434720', null, null),
  ('893842747', '제주소품샵 엘비', '소품샵', '제주시 시내', '액세서리', '제주특별자치도 제주시 남광로 187 대유상가 2층 214호', 'https://place.map.kakao.com/893842747', null, null),
  ('507507649', '호끄만거', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 중앙로13길 1-1 2층 (동문시장 안)', 'https://place.map.kakao.com/507507649', null, null),
  ('1612634957', '슬로모', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 산지로 43 2층', 'https://place.map.kakao.com/1612634957', null, null),
  ('1617799458', '온컬렉션뮤지엄', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 중앙로 191 1층', 'https://place.map.kakao.com/1617799458', null, null),
  ('1282703870', '오보에', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 중앙로19길 17 2층', 'https://place.map.kakao.com/1282703870', null, null),
  ('1825579070', '플라네하우스', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 관덕로11길 28', 'https://place.map.kakao.com/1825579070', null, null),
  ('1385491038', '망원만물', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 신산로 101 2층', 'https://place.map.kakao.com/1385491038', null, null),
  ('297774468', '초요일', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 용문로 128-1 1층', 'https://place.map.kakao.com/297774468', null, null),
  ('781829188', '피넛버터', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 정존7길 3 영주빌라 1층 102호', 'https://place.map.kakao.com/781829188', null, null),
  ('2088777852', '쎄뿌아뚜아', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 동광로 39 2층', 'https://place.map.kakao.com/2088777852', null, null),
  ('2116006866', '마음 세탁소', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 남성로 169 1층', 'https://place.map.kakao.com/2116006866', null, null),
  ('507235258', '샵가이아', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 전농로9길 32', 'https://place.map.kakao.com/507235258', null, null),
  ('1057574912', '리틀루인홈', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 신산로11길 10 1층', 'https://place.map.kakao.com/1057574912', null, null),
  ('1011656238', '아꼬미상점', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 칠성로길 38 1층', 'https://place.map.kakao.com/1011656238', null, null),
  ('60760808', '티티플라이 제주시점', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 진남로6길 22 2층', 'https://place.map.kakao.com/60760808', null, null),
  ('58188880', '제주아비아', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 칠성로길 41', 'https://place.map.kakao.com/58188880', null, null),
  ('1174198370', '오렌지타일', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 연삼로 793', 'https://place.map.kakao.com/1174198370', null, null),
  ('712747539', '디어리랜드', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 남광로4길 19 1층', 'https://place.map.kakao.com/712747539', null, null),
  ('1421813027', '스누피가든 라운지', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 공항로 2 제주공항 렌트카 셔틀하우스', 'https://place.map.kakao.com/1421813027', null, null),
  ('625603331', '프로젝트씨씨', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 선반로 37 별관 1층', 'https://place.map.kakao.com/625603331', null, null),
  ('693768750', '리즈샵', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 사라봉9길 12 1층', 'https://place.map.kakao.com/693768750', null, null),
  ('1703279846', '다온', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 동문로 97-1', 'https://place.map.kakao.com/1703279846', null, null),
  ('1278330698', 'J컬렉션', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 박성내동길 39 1층', 'https://place.map.kakao.com/1278330698', null, null),
  ('1465750529', '빌리지앤틱', '소품샵', '제주시 시내', '인테리어장식판매', '제주특별자치도 제주시 박성내서길 6 1층', 'https://place.map.kakao.com/1465750529', null, null),
  ('1720266691', '제주소품샵올망', '소품샵', '제주시 애월읍', '인테리어장식판매', '제주특별자치도 제주시 애월읍 어도봉남길 27 1층', 'https://place.map.kakao.com/1720266691', null, '{"one_liner": "소품 편집샵과 카페, 공방을 한곳에 모은 애월 골목 가게", "atmosphere": "애월 주택가 골목 안에 소품 편집샵과 카페, 공방이 함께 있는 공간입니다. 길고양이가 자주 드나들고 야외 공간도 있으며, 작은 소품이 많아 아이와 함께라면 조심하는 게 좋습니다.", "items": [{"name": "제주 느낌의 아기자기한 소품", "price": ""}, {"name": "자개모빌 원데이클래스 (약 1시간)", "price": "3만 5천 원 (게시일 미표기 출처)"}], "stay": "", "tip": "매일 11:00~18:00 운영하며 예약은 받지 않고 현장 접수만 하고, 클래스 일정은 인스타그램에 올립니다.", "note": "", "checked_at": "2026-12-01", "sources": [{"title": "제주소품샵 올망 (맘맘 여행정보, 게시일 미표기)", "url": "https://mom-mom.net/travel/places/6596076ce4384795b4eb6c64", "date": ""}]}'::jsonb),
  ('1672269995', '소길별하', '소품샵', '제주시 애월읍', '패션잡화점', '제주특별자치도 제주시 애월읍 소길남길 34-37', 'https://place.map.kakao.com/1672269995', null, '{"one_liner": "''효리네 민박'' 집을 고쳐 만든 제주 로컬 브랜드 편집숍", "atmosphere": "방송 ''효리네 민박''에 나온 집을 로컬 브랜드 편집숍으로 바꾼 곳입니다. 원래 쓰던 식탁·침대 프레임·옷장을 진열대로 쓰고 샤워실은 피팅룸과 작가 전시 공간이 되었으며, 창밖으로 나무가 보이는 것이 매력입니다.", "items": [{"name": "입장 (음료 1잔 포함)", "price": "8천 원 (2022년 기사 기준)"}, {"name": "공간 향 상품 (해브어스멜)", "price": ""}, {"name": "고쟁이바지 홈웨어·보자기 가방 등 패션잡화", "price": ""}, {"name": "감귤 친환경 세제·현무암 모양 소품·로즈마리 스머지 스틱", "price": ""}], "stay": "", "tip": "네이버 예약으로 미리 예약해야 들어갈 수 있습니다 (2022년 기사 기준).", "note": "2022-03 기사 기준이라 입장료·예약 방식이 바뀌었을 수 있음", "checked_at": "2026-12-01", "sources": [{"title": "효리네 민박을 바꾼 편집숍 소길별하 (헤이팝)", "url": "https://heypop.kr/n/28520", "date": "2022-03"}]}'::jsonb),
  ('1267909134', '탱글', '소품샵', '제주시 애월읍', '인테리어장식판매', '제주특별자치도 제주시 애월읍 애월로9길 12-7 1층', 'https://place.map.kakao.com/1267909134', null, null),
  ('1788852164', '귤귤스토어 애월점', '소품샵', '제주시 애월읍', '패션잡화점', '제주특별자치도 제주시 애월읍 애월로1길 24-13 1층', 'https://place.map.kakao.com/1788852164', null, null),
  ('1040790363', '도코도코 클럽', '소품샵', '제주시 애월읍', '인테리어장식판매', '제주특별자치도 제주시 애월읍 일주서로 6365 1층 101호', 'https://place.map.kakao.com/1040790363', null, null),
  ('2025871250', '제주소품샵 시키 애월점', '소품샵', '제주시 애월읍', '인테리어장식판매', '제주특별자치도 제주시 애월읍 애월해안로 566', 'https://place.map.kakao.com/2025871250', null, null),
  ('363950253', '메리무드 소품샵', '소품샵', '제주시 애월읍', '인테리어장식판매', '제주특별자치도 제주시 애월읍 애월로 29 지하층', 'https://place.map.kakao.com/363950253', null, null),
  ('1335488458', '메르씨모나미', '소품샵', '제주시 애월읍', '인테리어장식판매', '제주특별자치도 제주시 애월읍 애월로11길 13 바깥채 1층', 'https://place.map.kakao.com/1335488458', null, null),
  ('550704911', '테리베리스', '소품샵', '제주시 애월읍', '인테리어장식판매', '제주특별자치도 제주시 애월읍 애월해안로 274 1층', 'https://place.map.kakao.com/550704911', null, null),
  ('2140476296', '리썸룸', '소품샵', '제주시 애월읍', '인테리어장식판매', '제주특별자치도 제주시 애월읍 광성로 256-2 1층', 'https://place.map.kakao.com/2140476296', null, null),
  ('1562720633', '제주소품샵 드문', '소품샵', '제주시 애월읍', '문구,사무용품', '제주특별자치도 제주시 애월읍 구엄길 74 1층', 'https://place.map.kakao.com/1562720633', null, null),
  ('1430353863', '한림페이보릿', '소품샵', '제주시 애월읍', '인테리어장식판매', '제주특별자치도 제주시 애월읍 중엄3길 52 1층', 'https://place.map.kakao.com/1430353863', null, null),
  ('1930425703', '뚜띠콜로리 뮤제오', '소품샵', '제주시 애월읍', '인테리어장식판매', '제주특별자치도 제주시 애월읍 장전로 109-12', 'https://place.map.kakao.com/1930425703', null, null),
  ('944373295', '누누상점', '소품샵', '제주시 애월읍', '패션잡화점', '제주특별자치도 제주시 애월읍 애월로 37', 'https://place.map.kakao.com/944373295', null, null),
  ('41754431', '줍줍', '소품샵', '제주시 애월읍', '패션잡화점', '제주특별자치도 제주시 애월읍 하귀9길 31-1 1층', 'https://place.map.kakao.com/41754431', null, null),
  ('1713239435', '숲을걷다', '소품샵', '제주시 애월읍', '인테리어장식판매', '제주특별자치도 제주시 애월읍 곽지1길 26-9 1층', 'https://place.map.kakao.com/1713239435', null, null),
  ('1515444629', '하루코 잡화점', '소품샵', '제주시 애월읍', '인테리어장식판매', '제주특별자치도 제주시 애월읍 곽지1길 14', 'https://place.map.kakao.com/1515444629', null, null),
  ('1375076003', '곳간제주', '소품샵', '제주시 애월읍', '인테리어장식판매', '제주특별자치도 제주시 애월읍 상가중길 8 1층', 'https://place.map.kakao.com/1375076003', null, null),
  ('1708307763', '움직이는잡화점', '소품샵', '제주시 애월읍', '인테리어장식판매', '제주특별자치도 제주시 애월읍 하귀로23길 8', 'https://place.map.kakao.com/1708307763', null, null),
  ('1741284489', '엠피큐상점', '소품샵', '제주시 애월읍', '인테리어장식판매', '제주특별자치도 제주시 애월읍 어음10길 14', 'https://place.map.kakao.com/1741284489', null, null),
  ('292750695', '잔트', '소품샵', '제주시 애월읍', '인테리어장식판매', '제주특별자치도 제주시 애월읍 광성로 281 1층', 'https://place.map.kakao.com/292750695', null, null),
  ('570987870', '고재', '소품샵', '제주시 애월읍', '인테리어장식판매', '제주특별자치도 제주시 애월읍 중산간서로 6566-3 1층', 'https://place.map.kakao.com/570987870', null, null),
  ('1177976996', '호다보난엠제이', '소품샵', '제주시 애월읍', '인테리어장식판매', '제주특별자치도 제주시 애월읍 하귀로23길 8 1층', 'https://place.map.kakao.com/1177976996', null, null),
  ('816294562', '부쉬부쉬캠핑랩', '소품샵', '제주시 애월읍', '인테리어장식판매', '제주특별자치도 제주시 애월읍 곽지8길 23-9 2층', 'https://place.map.kakao.com/816294562', null, null),
  ('350369255', '무용한회화가게', '소품샵', '제주시 애월읍', '인테리어장식판매', '제주특별자치도 제주시 애월읍 봉성로 53', 'https://place.map.kakao.com/350369255', null, null),
  ('1453140837', '글씨정미소', '소품샵', '제주시 애월읍', '골동품', '제주특별자치도 제주시 애월읍 하가로 146', 'https://place.map.kakao.com/1453140837', null, null),
  ('1903414852', '제주소품관', '소품샵', '제주시 우도면', '인테리어장식판매', '제주특별자치도 제주시 우도면 우도해안길 630', 'https://place.map.kakao.com/1903414852', null, null),
  ('1829075124', '빛나는산호섬', '소품샵', '제주시 우도면', '인테리어장식판매', '제주특별자치도 제주시 우도면 우도해안길 276 1층', 'https://place.map.kakao.com/1829075124', null, null),
  ('969848306', '943스튜디오', '소품샵', '제주시 조천읍', '인테리어장식판매', '제주특별자치도 제주시 조천읍 함덕16길 52-1', 'https://place.map.kakao.com/969848306', null, null),
  ('184085103', '만두상점', '소품샵', '제주시 조천읍', '인테리어장식판매', '제주특별자치도 제주시 조천읍 함덕남14길 6', 'https://place.map.kakao.com/184085103', null, null),
  ('979043195', '사가냥', '소품샵', '제주시 조천읍', '인테리어장식판매', '제주특별자치도 제주시 조천읍 신북로 453 1층', 'https://place.map.kakao.com/979043195', null, null),
  ('152850413', '또복상점', '소품샵', '제주시 조천읍', '인테리어장식판매', '제주특별자치도 제주시 조천읍 일주동로 1376 1층', 'https://place.map.kakao.com/152850413', null, null),
  ('698104856', '루인홈', '소품샵', '제주시 조천읍', '인테리어장식판매', '제주특별자치도 제주시 조천읍 중산간동로 804-64', 'https://place.map.kakao.com/698104856', null, null),
  ('1776044502', '어나더우드스토어', '소품샵', '제주시 조천읍', '인테리어장식판매', '제주특별자치도 제주시 조천읍 함덕로 32 B동 2층', 'https://place.map.kakao.com/1776044502', null, null),
  ('1430312840', '우애', '소품샵', '제주시 조천읍', '인테리어장식판매', '제주특별자치도 제주시 조천읍 와선로 72-99 1층', 'https://place.map.kakao.com/1430312840', null, null),
  ('1460080113', '내가좋아해', '소품샵', '제주시 조천읍', '인테리어장식판매', '제주특별자치도 제주시 조천읍 신촌9길 36', 'https://place.map.kakao.com/1460080113', null, null),
  ('460140403', '윰마', '소품샵', '제주시 조천읍', '인테리어장식판매', '제주특별자치도 제주시 조천읍 함와로 302 1층', 'https://place.map.kakao.com/460140403', null, null),
  ('439331870', '그림쟁이몬나니', '소품샵', '제주시 조천읍', '인테리어장식판매', '제주특별자치도 제주시 조천읍 신북로 524 1층 103호', 'https://place.map.kakao.com/439331870', null, null),
  ('1466963148', '사계절, 제주', '소품샵', '제주시 조천읍', '인테리어장식판매', '제주특별자치도 제주시 조천읍 조함해안로 496 1층', 'https://place.map.kakao.com/1466963148', null, null),
  ('191336153', '취향지구', '소품샵', '제주시 조천읍', '인테리어장식판매', '제주특별자치도 제주시 조천읍 조함해안로 46', 'https://place.map.kakao.com/191336153', null, null),
  ('2028723662', '여저니', '소품샵', '제주시 조천읍', '인테리어장식판매', '제주특별자치도 제주시 조천읍 대흘2길 4', 'https://place.map.kakao.com/2028723662', null, null),
  ('254019356', '제주와숨쉬다,숨비', '소품샵', '제주시 조천읍', '인테리어장식판매', '제주특별자치도 제주시 조천읍 함덕8길 35-7', 'https://place.map.kakao.com/254019356', null, null),
  ('2068767501', '레이어룸', '소품샵', '제주시 조천읍', '인테리어장식판매', '제주특별자치도 제주시 조천읍 선흘동2길 20-7 2층', 'https://place.map.kakao.com/2068767501', null, null),
  ('1265981666', '서우숲', '소품샵', '제주시 조천읍', '인테리어장식판매', '제주특별자치도 제주시 조천읍 함덕7길 11 1층', 'https://place.map.kakao.com/1265981666', null, null),
  ('476787474', '그린돌', '소품샵', '제주시 조천읍', '인테리어장식판매', '제주특별자치도 제주시 조천읍 함덕19길 5 1층', 'https://place.map.kakao.com/476787474', null, null),
  ('516818136', '헬레네감사헌느', '소품샵', '제주시 조천읍', '인테리어장식판매', '제주특별자치도 제주시 조천읍 함와로 566-29 스위스마을 213동', 'https://place.map.kakao.com/516818136', null, null),
  ('1453478922', '부엉이', '소품샵', '제주시 조천읍', '인테리어장식판매', '제주특별자치도 제주시 조천읍 함와로 566-27 스위스마을 110동 1층', 'https://place.map.kakao.com/1453478922', null, null),
  ('1222205481', '소품샵 숲', '소품샵', '제주시 조천읍', '생활용품점', '제주특별자치도 제주시 조천읍 함덕8길 47-17', 'https://place.map.kakao.com/1222205481', null, null),
  ('987964787', '밀크홀', '소품샵', '제주시 한경면', '인테리어장식판매', '제주특별자치도 제주시 한경면 판조로 428 1층', 'https://place.map.kakao.com/987964787', null, null),
  ('1722458970', '용수리복덕방', '소품샵', '제주시 한경면', '인테리어장식판매', '제주특별자치도 제주시 한경면 용수1길 82 1층', 'https://place.map.kakao.com/1722458970', null, null),
  ('291778404', '세컨라움', '소품샵', '제주시 한경면', '인테리어장식판매', '제주특별자치도 제주시 한경면 중산간서로 3344', 'https://place.map.kakao.com/291778404', null, null),
  ('556420124', '데코로지', '소품샵', '제주시 한경면', '인테리어장식판매', '제주특별자치도 제주시 한경면 용금로 438', 'https://place.map.kakao.com/556420124', null, null),
  ('752459708', '수풀', '소품샵', '제주시 한림읍', '인테리어장식판매', '제주특별자치도 제주시 한림읍 한수풀로 36 2층', 'https://place.map.kakao.com/752459708', null, null),
  ('1853550850', '제주소품샵 시키 협재점', '소품샵', '제주시 한림읍', '인테리어장식판매', '제주특별자치도 제주시 한림읍 한림해안로 9 2층', 'https://place.map.kakao.com/1853550850', null, null),
  ('2095299060', '서쪽가게', '소품샵', '제주시 한림읍', '인테리어장식판매', '제주특별자치도 제주시 한림읍 한림로 372-7', 'https://place.map.kakao.com/2095299060', null, null),
  ('1109099217', '가르송티미드 제주점', '소품샵', '제주시 한림읍', '인테리어장식판매', '제주특별자치도 제주시 한림읍 한림로 542 1층', 'https://place.map.kakao.com/1109099217', null, null),
  ('801041363', '기완상점', '소품샵', '제주시 한림읍', '인테리어장식판매', '제주특별자치도 제주시 한림읍 한림로 336 2층', 'https://place.map.kakao.com/801041363', null, null),
  ('1746452516', '후르츨리 협재점', '소품샵', '제주시 한림읍', '인테리어장식판매', '제주특별자치도 제주시 한림읍 한림로 328 2층', 'https://place.map.kakao.com/1746452516', null, null),
  ('1364041042', '블루다이아몬드', '소품샵', '제주시 한림읍', '주방용품', '제주특별자치도 제주시 한림읍 금악로 22', 'https://place.map.kakao.com/1364041042', null, null),
  ('287816509', '코앞에바다', '소품샵', '제주시 한림읍', '생활용품점', '제주특별자치도 제주시 한림읍 협재6길 1 1층', 'https://place.map.kakao.com/287816509', null, null),
  ('1402057254', '베이컨시', '소품샵', '제주시 한림읍', '인테리어장식판매', '제주특별자치도 제주시 한림읍 배령연대로 24', 'https://place.map.kakao.com/1402057254', null, null),
  ('737606520', '안온점', '소품샵', '제주시 한림읍', '인테리어장식판매', '제주특별자치도 제주시 한림읍 금능길 12 상가 1층', 'https://place.map.kakao.com/737606520', null, null),
  ('1766917570', '페인트온테이블', '소품샵', '제주시 한림읍', '인테리어장식판매', '제주특별자치도 제주시 한림읍 한수풀로 180 대림리사무소 내 2층', 'https://place.map.kakao.com/1766917570', null, null),
  ('982416146', '흰백', '소품샵', '제주시 한림읍', '인테리어장식판매', '제주특별자치도 제주시 한림읍 한림로 541 1층', 'https://place.map.kakao.com/982416146', null, null),
  ('1575748680', '움비', '소품샵', '제주시 한림읍', '생활용품점', '제주특별자치도 제주시 한림읍 명랑로 8 2층', 'https://place.map.kakao.com/1575748680', null, null),
  ('1273891084', '고래상점', '소품샵', '제주시 한림읍', '인테리어장식판매', '제주특별자치도 제주시 한림읍 한림로 335 1층', 'https://place.map.kakao.com/1273891084', null, null),
  ('1851846103', '제주소품샵 민트지 협재점', '소품샵', '제주시 한림읍', '인테리어장식판매', '제주특별자치도 제주시 한림읍 협재1길 54', 'https://place.map.kakao.com/1851846103', null, null),
  ('1648770565', '위어즈', '소품샵', '제주시 한림읍', '인테리어장식판매', '제주특별자치도 제주시 한림읍 한림해안로 272 1층', 'https://place.map.kakao.com/1648770565', null, null),
  ('1983569434', '킨지하우스', '소품샵', '제주시 한림읍', '패션잡화점', '제주특별자치도 제주시 한림읍 한림상로 15-5 1층', 'https://place.map.kakao.com/1983569434', null, null),
  ('892558398', '수수께끼선물가게', '소품샵', '제주시 한림읍', '인테리어장식판매', '제주특별자치도 제주시 한림읍 귀덕5길 33 104호', 'https://place.map.kakao.com/892558398', null, null),
  ('1301708295', '아임칩스', '소품샵', '제주시 한림읍', '인테리어장식판매', '제주특별자치도 제주시 한림읍 한림로4길 27 1층', 'https://place.map.kakao.com/1301708295', null, null),
  ('710576189', '요소', '소품샵', '제주시 한림읍', '인테리어장식판매', '제주특별자치도 제주시 한림읍 한림로 232 하비스트 2층', 'https://place.map.kakao.com/710576189', null, null),
  ('667806838', '썸띵', '소품샵', '제주시 한림읍', '인테리어장식판매', '제주특별자치도 제주시 한림읍 금능길 61 1층', 'https://place.map.kakao.com/667806838', null, null),
  ('1990718440', '휘소가치', '소품샵', '제주시 한림읍', '인테리어장식판매', '제주특별자치도 제주시 한림읍 한림로 349-1', 'https://place.map.kakao.com/1990718440', null, null),
  ('1788398471', '오어댓', '소품샵', '제주시 한림읍', '인테리어장식판매', '제주특별자치도 제주시 한림읍 금악목장길 2', 'https://place.map.kakao.com/1788398471', null, null),
  ('1627183484', '쁘띠동백', '기념품샵', '서귀포시 남원읍', '기념품판매', '제주특별자치도 서귀포시 남원읍 태위로 278 1층', 'https://place.map.kakao.com/1627183484', null, null),
  ('1412794657', '제주베네핏', '기념품샵', '서귀포시 대정읍', '기념품판매', '제주특별자치도 서귀포시 대정읍 추사로38번길 118-66 1층', 'https://place.map.kakao.com/1412794657', null, null),
  ('767322313', '안녕성산', '기념품샵', '서귀포시 성산읍', '기념품판매', '제주특별자치도 서귀포시 성산읍 일출로 270-1 (일출봉 공영주차장 안)', 'https://place.map.kakao.com/767322313', null, null),
  ('1109671875', '제주선물가게', '기념품샵', '서귀포시 성산읍', '기념품판매', '제주특별자치도 서귀포시 성산읍 섭지코지로25번길 116', 'https://place.map.kakao.com/1109671875', null, null),
  ('2125911338', '올레파머스 성산점', '기념품샵', '서귀포시 성산읍', '기념품판매', '제주특별자치도 서귀포시 성산읍 서성일로 1244-9', 'https://place.map.kakao.com/2125911338', null, null),
  ('4786598', '제주애퐁당 성산점', '기념품샵', '서귀포시 성산읍', '기념품판매', '제주특별자치도 서귀포시 성산읍 일출로 284-4 2층', 'https://place.map.kakao.com/4786598', null, null),
  ('1866764390', '오조상점', '기념품샵', '서귀포시 성산읍', '기념품판매', '제주특별자치도 서귀포시 성산읍 오조로80번길 18', 'https://place.map.kakao.com/1866764390', null, null),
  ('1381495518', '일출나라', '기념품샵', '서귀포시 성산읍', '기념품판매', '제주특별자치도 서귀포시 성산읍 일출로 284-13', 'https://place.map.kakao.com/1381495518', null, null),
  ('580201840', '이쁜선물가게', '기념품샵', '서귀포시 성산읍', '기념품판매', '제주특별자치도 서귀포시 성산읍 일출로 284-13', 'https://place.map.kakao.com/580201840', null, null),
  ('1475207655', '성산선물가게', '기념품샵', '서귀포시 성산읍', '기념품판매', '제주특별자치도 서귀포시 성산읍 일출로 261', 'https://place.map.kakao.com/1475207655', null, null),
  ('1803142031', '선물고팡 중문점', '기념품샵', '서귀포시 시내', '기념품판매', '제주특별자치도 서귀포시 중문관광로 154-17 1층', 'https://place.map.kakao.com/1803142031', null, null),
  ('447666758', '펠롱도채비', '기념품샵', '서귀포시 시내', '기념품판매', '제주특별자치도 서귀포시 하예로 5 1층', 'https://place.map.kakao.com/447666758', null, null),
  ('643595061', '소꿉노리', '기념품샵', '서귀포시 시내', '기념품판매', '제주특별자치도 서귀포시 중앙로48번길 15 1층', 'https://place.map.kakao.com/643595061', null, null),
  ('2095612103', '선물가게바나나 중문점', '기념품샵', '서귀포시 시내', '기념품판매', '제주특별자치도 서귀포시 일주서로 875', 'https://place.map.kakao.com/2095612103', null, null),
  ('1359294954', '제주소나이 시장점', '기념품샵', '서귀포시 시내', '기념품판매', '제주특별자치도 서귀포시 중정로73번길 9', 'https://place.map.kakao.com/1359294954', null, null),
  ('673673486', '돌멩이감성소품', '기념품샵', '서귀포시 시내', '기념품판매', '제주특별자치도 서귀포시 중앙로54번길 38 2층', 'https://place.map.kakao.com/673673486', null, null),
  ('1584893752', '테디제주 바이올레', '기념품샵', '서귀포시 시내', '기념품판매', '제주특별자치도 서귀포시 이중섭로 2 1층', 'https://place.map.kakao.com/1584893752', null, null),
  ('1996075258', '제주별책부록', '기념품샵', '서귀포시 시내', '기념품판매', '제주특별자치도 서귀포시 중정로 19 1층', 'https://place.map.kakao.com/1996075258', null, null),
  ('1970120632', '제미니마켓', '기념품샵', '서귀포시 시내', '기념품판매', '제주특별자치도 서귀포시 쇠소깍로 128 1층', 'https://place.map.kakao.com/1970120632', null, null),
  ('2106206553', '노란집', '기념품샵', '서귀포시 시내', '기념품판매', '제주특별자치도 서귀포시 중정로73번길 18-1 1층', 'https://place.map.kakao.com/2106206553', null, null),
  ('1016185045', '제주소나이 쇠소깍점', '기념품샵', '서귀포시 시내', '기념품판매', '제주특별자치도 서귀포시 쇠소깍로 151-8', 'https://place.map.kakao.com/1016185045', null, null),
  ('192540912', '들령가게', '기념품샵', '서귀포시 시내', '기념품판매', '제주특별자치도 서귀포시 중앙로42번길 27', 'https://place.map.kakao.com/192540912', null, null),
  ('12976854', '호성이네빛나는선물가게', '기념품샵', '서귀포시 시내', '기념품판매', '제주특별자치도 서귀포시 중앙로54번길 34 1층', 'https://place.map.kakao.com/12976854', null, null),
  ('704661069', '바다보석', '기념품샵', '서귀포시 시내', '기념품판매', '제주특별자치도 서귀포시 중정로 71', 'https://place.map.kakao.com/704661069', null, null),
  ('1374648117', '사이의시간', '기념품샵', '서귀포시 시내', '기념품판매', '제주특별자치도 서귀포시 중정로61번길 19', 'https://place.map.kakao.com/1374648117', null, null),
  ('1325929397', '레인보우제주', '기념품샵', '서귀포시 시내', '기념품판매', '제주특별자치도 서귀포시 중앙로42번길 19', 'https://place.map.kakao.com/1325929397', null, null),
  ('899319830', '섬결', '기념품샵', '서귀포시 시내', '기념품판매', '제주특별자치도 서귀포시 중앙로 19 1층', 'https://place.map.kakao.com/899319830', null, null),
  ('1092995255', '제주고장', '기념품샵', '서귀포시 시내', '기념품판매', '제주특별자치도 서귀포시 중산간동로 8462-2 임업인복합문화센터 2층', 'https://place.map.kakao.com/1092995255', null, null),
  ('1792232309', '레인보우제주 매일올레시장2호점', '기념품샵', '서귀포시 시내', '기념품판매', '제주특별자치도 서귀포시 중앙로48번길 19', 'https://place.map.kakao.com/1792232309', null, null),
  ('143095390', '옐로우스토어', '기념품샵', '서귀포시 안덕면', '기념품판매', '제주특별자치도 서귀포시 안덕면 사계남로 195 1층', 'https://place.map.kakao.com/143095390', null, null),
  ('1333285167', '담꼬', '기념품샵', '서귀포시 안덕면', '기념품판매', '제주특별자치도 서귀포시 안덕면 한창로 106', 'https://place.map.kakao.com/1333285167', null, null),
  ('2057589810', '선물U', '기념품샵', '서귀포시 안덕면', '기념품판매', '제주특별자치도 서귀포시 안덕면 일주서로 1355 1층', 'https://place.map.kakao.com/2057589810', null, null),
  ('1535759932', '기억해제주', '기념품샵', '서귀포시 안덕면', '기념품판매', '제주특별자치도 서귀포시 안덕면 중산간서로 1907 1층', 'https://place.map.kakao.com/1535759932', null, null),
  ('1821934482', '제주소나이 산방산점', '기념품샵', '서귀포시 안덕면', '기념품판매', '제주특별자치도 서귀포시 안덕면 사계로114번길 54-58 2호동', 'https://place.map.kakao.com/1821934482', null, null),
  ('1382373825', '라봉샵', '기념품샵', '서귀포시 안덕면', '기념품판매', '제주특별자치도 서귀포시 안덕면 사계남로216번길 29 A동 1층 106호', 'https://place.map.kakao.com/1382373825', null, null),
  ('3914536', '란나선물가게', '기념품샵', '서귀포시 안덕면', '기념품판매', '제주특별자치도 서귀포시 안덕면 화순로 230', 'https://place.map.kakao.com/3914536', null, null),
  ('1605981535', '고사리상점', '기념품샵', '서귀포시 안덕면', '기념품판매', '제주특별자치도 서귀포시 안덕면 사계남로84번길 4-7', 'https://place.map.kakao.com/1605981535', null, null),
  ('1854542930', '제주신화플라자', '기념품샵', '서귀포시 안덕면', '기념품판매', '제주특별자치도 서귀포시 안덕면 평화로 801 1층', 'https://place.map.kakao.com/1854542930', null, null),
  ('1817747870', '달무지개', '기념품샵', '서귀포시 표선면', '기념품판매', '제주특별자치도 서귀포시 표선면 표선동서로 204', 'https://place.map.kakao.com/1817747870', null, null),
  ('8480453', '원님모루', '기념품샵', '서귀포시 표선면', '기념품판매', '제주특별자치도 서귀포시 표선면 서성일로 45', 'https://place.map.kakao.com/8480453', null, null),
  ('12892440', '우리집', '기념품샵', '서귀포시 표선면', '기념품판매', '제주특별자치도 서귀포시 표선면 성읍정의현로 80', 'https://place.map.kakao.com/12892440', null, null),
  ('17161966', '성읍민속마을비바리특산품', '기념품샵', '서귀포시 표선면', '기념품판매', '제주특별자치도 서귀포시 표선면 성읍정의현로22번길 7', 'https://place.map.kakao.com/17161966', null, null),
  ('1580360403', '아일랜드라운지', '기념품샵', '제주시 구좌읍', '기념품판매', '제주특별자치도 제주시 구좌읍 해맞이해안로 1032 1-2층', 'https://place.map.kakao.com/1580360403', null, null),
  ('27068214', '여름문구사', '기념품샵', '제주시 구좌읍', '기념품판매', '제주특별자치도 제주시 구좌읍 구좌로 77 1층', 'https://place.map.kakao.com/27068214', null, null),
  ('1082720352', '오르머', '기념품샵', '제주시 구좌읍', '기념품판매', '제주특별자치도 제주시 구좌읍 비자림로 1661-13 1층', 'https://place.map.kakao.com/1082720352', null, null),
  ('1254860353', '세화씨문방구', '기념품샵', '제주시 구좌읍', '기념품판매', '제주특별자치도 제주시 구좌읍 해맞이해안로 1450-1', 'https://place.map.kakao.com/1254860353', null, null),
  ('1754486108', '눈목', '기념품샵', '제주시 구좌읍', '기념품판매', '제주특별자치도 제주시 구좌읍 중산간동로 2254', 'https://place.map.kakao.com/1754486108', null, null),
  ('809244217', '소랑스런제주 구좌점', '기념품샵', '제주시 구좌읍', '기념품판매', '제주특별자치도 제주시 구좌읍 동복로 83-1 제2동 1층', 'https://place.map.kakao.com/809244217', null, null),
  ('484326928', '도르멍쉼팡', '기념품샵', '제주시 구좌읍', '기념품판매', '제주특별자치도 제주시 구좌읍 해맞이해안로 1088 1층', 'https://place.map.kakao.com/484326928', null, null),
  ('25919683', '제주이야기 행원본점', '기념품샵', '제주시 구좌읍', '기념품판매', '제주특별자치도 제주시 구좌읍 행원로13길 67', 'https://place.map.kakao.com/25919683', null, null),
  ('697273248', '달랑제주소품샵', '기념품샵', '제주시 구좌읍', '기념품판매', '제주특별자치도 제주시 구좌읍 하도13길 51-1', 'https://place.map.kakao.com/697273248', null, null),
  ('879393086', '돌코롬소품샵', '기념품샵', '제주시 구좌읍', '기념품판매', '제주특별자치도 제주시 구좌읍 해맞이해안로 486 1층', 'https://place.map.kakao.com/879393086', null, null),
  ('25118051', '바이제주', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 서해안로 626 A,B동', 'https://place.map.kakao.com/25118051', null, '{"one_liner": "작가 300명의 수공예품을 모아 파는 해안도로 공예 소품샵", "atmosphere": "수공예 작가 약 300명과 함께 만든 공예품 매장으로 소개됩니다. 1층에는 아기자기한 판매 공간이 있고, 2층에는 바다가 보이는 손님 라운지가 있습니다.", "items": [{"name": "수공예 액세서리", "price": ""}, {"name": "방향제·디퓨저", "price": ""}, {"name": "문구류", "price": ""}], "stay": "", "tip": "연중무휴로 09:00~21:30에 열고 주차장이 넓다고 안내되어 있습니다(2025년 등록 정보).", "note": "", "checked_at": "2026-12-01", "sources": [{"title": "By Jeju (바이제주) - ktriptips (한국관광공사 데이터 기반)", "url": "https://www.ktriptips.com/eng/shopping/3583943", "date": "2025-12"}]}'::jsonb),
  ('1467881748', '어바웃제주', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 서해안로 66 1층', 'https://place.map.kakao.com/1467881748', null, null),
  ('2058181539', '선물고팡 공항점', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 월성로 15 1층', 'https://place.map.kakao.com/2058181539', null, null),
  ('1925865404', '도두슈퍼마켓', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 서해안로 135 1층', 'https://place.map.kakao.com/1925865404', null, '{"one_liner": "캐릭터 인형과 제주 한정 굿즈가 가득한 공항 근처 소품샵", "atmosphere": "입구에 인형 포토존이 있어 가족끼리 사진을 찍고 들어가는 곳으로 소개됩니다. 인기 캐릭터 인형과 팬시 소품이 가득합니다.", "items": [{"name": "키티·치이카와·몬치치·빵빵이 등 캐릭터 인형", "price": ""}, {"name": "감귤·돌하르방·해녀 옷 제주 한정 키티 굿즈", "price": ""}, {"name": "팬시 소품", "price": ""}], "stay": "", "tip": "매일 11:00~20:00 열고 예약 없이 방문합니다. 건물에 3대 정도 댈 수 있는 주차장이 있습니다.", "note": "", "checked_at": "2026-12-01", "sources": [{"title": "캐릭터 굿즈와 제주 한정 기념품이 가득한 소품샵 (맘맘)", "url": "https://mom-mom.net/travel/places/6acd9aa193af262589b328f8", "date": ""}]}'::jsonb),
  ('2044167959', '도두몰제주소품샵 제주공항점', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 서해안로 360-4', 'https://place.map.kakao.com/2044167959', null, null),
  ('1895021903', '제주로컬 썸제주', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 일주서로 7815 1층', 'https://place.map.kakao.com/1895021903', null, null),
  ('670982182', '귤귤스토어 도두점', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 서해안로 238 1-2층', 'https://place.map.kakao.com/670982182', null, null),
  ('1900362893', '이상한선물가게앨리스', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 1100로 3045 블루동 1호', 'https://place.map.kakao.com/1900362893', null, null),
  ('2038013988', '우디버디', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 북성로 31 1층', 'https://place.map.kakao.com/2038013988', null, null),
  ('1787823114', '하이제주', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 노연로 81 1층', 'https://place.map.kakao.com/1787823114', null, null),
  ('691861870', '마이제주기프트', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 삼무로 35 1층', 'https://place.map.kakao.com/691861870', null, null),
  ('22304721', '더아일랜더', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 관덕로4길 7 1-2층', 'https://place.map.kakao.com/22304721', null, null),
  ('1085999336', '샵제주 공항점', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 다호북길 109 2층', 'https://place.map.kakao.com/1085999336', null, null),
  ('1708252741', '제주애퐁당 공항점', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 중앙로3길 16 1-2층', 'https://place.map.kakao.com/1708252741', null, null),
  ('285752094', '소랑스런제주 연동점', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 노연로 87 1층 102호', 'https://place.map.kakao.com/285752094', null, null),
  ('244366395', '조랑말을탄돈키호테', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 노연로 33', 'https://place.map.kakao.com/244366395', null, null),
  ('2056679785', '블랙노즈인제주', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 1100로 3047 1층', 'https://place.map.kakao.com/2056679785', null, null),
  ('1247141847', '제이샵 제주공항점', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 서해안로 360 1층', 'https://place.map.kakao.com/1247141847', null, null),
  ('210230272', '선물가게바나나 신제주점', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 노연로 94 1층', 'https://place.map.kakao.com/210230272', null, null),
  ('2003666528', '디마노', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 중앙로8길 11 2층', 'https://place.map.kakao.com/2003666528', null, null),
  ('25863931', '이제주숍', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 연삼로 473 1층', 'https://place.map.kakao.com/25863931', null, null),
  ('1831871357', '제주오라쇼핑', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 오남로 118', 'https://place.map.kakao.com/1831871357', null, null),
  ('1696156360', '제주백화점', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 연북로 740', 'https://place.map.kakao.com/1696156360', null, null),
  ('27053059', '본제주', '기념품샵', '제주시 시내', '기념품판매', '제주특별자치도 제주시 연북로 377', 'https://place.map.kakao.com/27053059', null, null),
  ('83525038', '한담몰', '기념품샵', '제주시 애월읍', '기념품판매', '제주특별자치도 제주시 애월읍 애월로1길 7', 'https://place.map.kakao.com/83525038', null, null),
  ('378536424', '무무제주', '기념품샵', '제주시 애월읍', '기념품판매', '제주특별자치도 제주시 애월읍 봉성로3길 11', 'https://place.map.kakao.com/378536424', null, null),
  ('616772343', '포코아포코', '기념품샵', '제주시 애월읍', '기념품판매', '제주특별자치도 제주시 애월읍 하귀로23길 12-1', 'https://place.map.kakao.com/616772343', null, null),
  ('925939630', '제주고래감성소품', '기념품샵', '제주시 애월읍', '기념품판매', '제주특별자치도 제주시 애월읍 애월해안로 390 1-2층', 'https://place.map.kakao.com/925939630', null, null),
  ('233162302', '소소한담', '기념품샵', '제주시 애월읍', '기념품판매', '제주특별자치도 제주시 애월읍 일주서로 6691 1층', 'https://place.map.kakao.com/233162302', null, null),
  ('1420836766', '티티플라이', '기념품샵', '제주시 애월읍', '기념품판매', '제주특별자치도 제주시 애월읍 애월로 11', 'https://place.map.kakao.com/1420836766', null, null),
  ('701715068', '샵 제주 애월점', '기념품샵', '제주시 애월읍', '기념품판매', '제주특별자치도 제주시 애월읍 애월해안로 867 1층', 'https://place.map.kakao.com/701715068', null, null),
  ('633604858', '미유 애월점', '기념품샵', '제주시 애월읍', '기념품판매', '제주특별자치도 제주시 애월읍 애월해안로 612 1층', 'https://place.map.kakao.com/633604858', null, null),
  ('1890502116', '룰루랄라인제주', '기념품샵', '제주시 애월읍', '기념품판매', '제주특별자치도 제주시 애월읍 애월로1길 6', 'https://place.map.kakao.com/1890502116', null, null),
  ('330839054', '우도i', '기념품샵', '제주시 우도면', '기념품판매', '제주특별자치도 제주시 우도면 우도해안길 792 1층', 'https://place.map.kakao.com/330839054', null, null),
  ('1546919013', '제주규리', '기념품샵', '제주시 우도면', '기념품판매', '제주특별자치도 제주시 우도면 우도해안길 774', 'https://place.map.kakao.com/1546919013', null, null),
  ('2135313552', '천진낭만', '기념품샵', '제주시 우도면', '기념품판매', '제주특별자치도 제주시 우도면 우도해안길 108', 'https://place.map.kakao.com/2135313552', null, null),
  ('1687447697', '제주하니', '기념품샵', '제주시 우도면', '기념품판매', '제주특별자치도 제주시 우도면 우도해안길 780-2', 'https://place.map.kakao.com/1687447697', null, null),
  ('1680169150', '선물고팡 함덕점', '기념품샵', '제주시 조천읍', '기념품판매', '제주특별자치도 제주시 조천읍 신북로 491-9 1층', 'https://place.map.kakao.com/1680169150', null, null),
  ('247665892', '종종제주', '기념품샵', '제주시 조천읍', '기념품판매', '제주특별자치도 제주시 조천읍 선교로 66 1층', 'https://place.map.kakao.com/247665892', null, null),
  ('1443504073', '달다제주 소품샵', '기념품샵', '제주시 조천읍', '기념품판매', '제주특별자치도 제주시 조천읍 조함해안로 9', 'https://place.map.kakao.com/1443504073', null, null),
  ('1618445330', '헬로제주', '기념품샵', '제주시 조천읍', '기념품판매', '제주특별자치도 제주시 조천읍 조함해안로 504', 'https://place.map.kakao.com/1618445330', null, null),
  ('2114424174', '숨비스피커', '기념품샵', '제주시 조천읍', '기념품판매', '제주특별자치도 제주시 조천읍 함덕8길 35-7 1층', 'https://place.map.kakao.com/2114424174', null, null),
  ('573133854', '선물가게바나나 함덕점', '기념품샵', '제주시 조천읍', '기념품판매', '제주특별자치도 제주시 조천읍 신북로 491-9 3층', 'https://place.map.kakao.com/573133854', null, null),
  ('672144003', '제주냥이 함덕점', '기념품샵', '제주시 조천읍', '기념품판매', '제주특별자치도 제주시 조천읍 신북로 551', 'https://place.map.kakao.com/672144003', null, null),
  ('879133733', '월정스캔들', '기념품샵', '제주시 조천읍', '기념품판매', '제주특별자치도 제주시 조천읍 함덕서2길 20', 'https://place.map.kakao.com/879133733', null, null),
  ('223872321', '제주소품 함덕점', '기념품샵', '제주시 조천읍', '기념품판매', '제주특별자치도 제주시 조천읍 평사길 7 1층', 'https://place.map.kakao.com/223872321', null, null),
  ('535516385', '마루쌀롱', '기념품샵', '제주시 한경면', '기념품판매', '제주특별자치도 제주시 한경면 신창1길 2 1층 2호', 'https://place.map.kakao.com/535516385', null, null),
  ('1722281592', '제주 기념품가게 협재 선물고팡', '기념품샵', '제주시 한림읍', '기념품판매', '제주특별자치도 제주시 한림읍 한림로 545 1층 102호', 'https://place.map.kakao.com/1722281592', null, null),
  ('27417792', '오달콤제주 협재점', '기념품샵', '제주시 한림읍', '기념품판매', '제주특별자치도 제주시 한림읍 한림로 340 1층', 'https://place.map.kakao.com/27417792', null, null),
  ('1814605009', '메리아일랜드', '기념품샵', '제주시 한림읍', '기념품판매', '제주특별자치도 제주시 한림읍 금능길 80 1층', 'https://place.map.kakao.com/1814605009', null, null),
  ('648311102', '아워아일랜드아워제주', '기념품샵', '제주시 한림읍', '기념품판매', '제주특별자치도 제주시 한림읍 협재1길 39 1층', 'https://place.map.kakao.com/648311102', null, null),
  ('283358792', '금능생각', '기념품샵', '제주시 한림읍', '기념품판매', '제주특별자치도 제주시 한림읍 금능길 89 1층', 'https://place.map.kakao.com/283358792', null, null),
  ('26848850', '디자인에이비', '기념품샵', '제주시 한림읍', '기념품판매', '제주특별자치도 제주시 한림읍 한림로 374 1층 102호', 'https://place.map.kakao.com/26848850', null, null),
  ('2090154700', '바다상점', '기념품샵', '제주시 한림읍', '기념품판매', '제주특별자치도 제주시 한림읍 한림로 354', 'https://place.map.kakao.com/2090154700', null, null),
  ('991808127', 'INANI', '공방', '서귀포시 남원읍', '미술,공예', '제주특별자치도 서귀포시 남원읍 태위로 119', 'https://place.map.kakao.com/991808127', null, null),
  ('1343210673', '낯선세라믹', '공방', '서귀포시 남원읍', '도자기', '제주특별자치도 서귀포시 남원읍 태위로 238-2', 'https://place.map.kakao.com/1343210673', null, null),
  ('245670237', '느루바오 무드메이커제주', '공방', '서귀포시 남원읍', '미술,공예', '제주특별자치도 서귀포시 남원읍 일주동로 8033', 'https://place.map.kakao.com/245670237', null, null),
  ('358571463', '공방노나메', '공방', '서귀포시 대정읍', '미술,공예', '제주특별자치도 서귀포시 대정읍 형제해안로 256-8 지하', 'https://place.map.kakao.com/358571463', null, null),
  ('950771929', '평화로53(p53)포터리', '공방', '서귀포시 대정읍', '도자기', '제주특별자치도 서귀포시 대정읍 평화로 53', 'https://place.map.kakao.com/950771929', null, null),
  ('166021152', '별빛작업실', '공방', '서귀포시 성산읍', '미술,공예', '제주특별자치도 서귀포시 성산읍 중산간동로 4122-9 1층', 'https://place.map.kakao.com/166021152', null, null),
  ('466082612', '오월공방 나무반지만들기 카페', '공방', '서귀포시 성산읍', '목공예', '제주특별자치도 서귀포시 성산읍 환해장성로 581', 'https://place.map.kakao.com/466082612', null, null),
  ('59907193', '혜방역', '공방', '서귀포시 성산읍', '미술,공예', '제주특별자치도 서귀포시 성산읍 오조로 62 1층', 'https://place.map.kakao.com/59907193', null, null),
  ('325866402', '삼달공방', '공방', '서귀포시 성산읍', '목공예', '제주특별자치도 서귀포시 성산읍 산성효자로 223', 'https://place.map.kakao.com/325866402', null, null),
  ('966772673', '올지지 아틀리에', '공방', '서귀포시 성산읍', '미술,공예', '제주특별자치도 서귀포시 성산읍 수산서남로 62', 'https://place.map.kakao.com/966772673', null, null),
  ('69194416', '포포공방', '공방', '서귀포시 성산읍', '미술,공예', '제주특별자치도 서귀포시 성산읍 오조로 93 1층', 'https://place.map.kakao.com/69194416', null, null),
  ('1837447461', '워크룸나인', '공방', '서귀포시 성산읍', '미술,공예', '제주특별자치도 서귀포시 성산읍 수시로10번길 17', 'https://place.map.kakao.com/1837447461', null, null),
  ('537890639', '화잠레더 성산포점', '공방', '서귀포시 성산읍', '미술,공예', '제주특별자치도 서귀포시 성산읍 고성동서로 33', 'https://place.map.kakao.com/537890639', null, null),
  ('1512843376', '바다야', '공방', '서귀포시 성산읍', '미술,공예', '제주특별자치도 서귀포시 성산읍 성산등용로17번길 55 A존 5호', 'https://place.map.kakao.com/1512843376', null, null),
  ('1714742289', '수작도자기공방', '공방', '서귀포시 시내', '도자기', '제주특별자치도 서귀포시 일주동로 8604 1층', 'https://place.map.kakao.com/1714742289', null, null),
  ('925699359', '세라믹팩토리아토', '공방', '서귀포시 시내', '도자기', '제주특별자치도 서귀포시 동홍로 349-1', 'https://place.map.kakao.com/925699359', null, null),
  ('878940963', '땅콩언니잡화점', '공방', '서귀포시 시내', '미술,공예', '제주특별자치도 서귀포시 천제연로207번길 7 더프라임시티 가동 106호', 'https://place.map.kakao.com/878940963', null, null),
  ('1162981839', '제주스런 서귀포공방', '공방', '서귀포시 시내', '미술,공예', '제주특별자치도 서귀포시 신동로67번길 49', 'https://place.map.kakao.com/1162981839', null, null),
  ('1685113864', '희희랑', '공방', '서귀포시 시내', '미술,공예', '제주특별자치도 서귀포시 신서로48번길 22 9층', 'https://place.map.kakao.com/1685113864', null, null),
  ('1079904577', '반지만들기 은답하라99.9', '공방', '서귀포시 시내', '미술,공예', '제주특별자치도 서귀포시 검은여로 191 BK빌딩 1층', 'https://place.map.kakao.com/1079904577', null, null),
  ('1919638519', '귤림공방', '공방', '서귀포시 시내', '가죽공예', '제주특별자치도 서귀포시 효돈로123번길 21-1', 'https://place.map.kakao.com/1919638519', null, null),
  ('404687050', '제주영 도예공방', '공방', '서귀포시 시내', '도자기', '제주특별자치도 서귀포시 서호중앙로 55 유포리아지식산업센터 A동 307호', 'https://place.map.kakao.com/404687050', null, null),
  ('522792049', '그레이스톤', '공방', '서귀포시 시내', '미술,공예', '제주특별자치도 서귀포시 말질로 217 2층', 'https://place.map.kakao.com/522792049', null, null),
  ('179157861', '행복공방', '공방', '서귀포시 시내', '도자기', '제주특별자치도 서귀포시 중산간서로 188', 'https://place.map.kakao.com/179157861', null, null),
  ('822829621', '제주유리공방', '공방', '서귀포시 시내', '미술,공예', '제주특별자치도 서귀포시 일주서로 486 1층', 'https://place.map.kakao.com/822829621', null, null),
  ('611617912', '서준공방', '공방', '서귀포시 시내', '미술,공예', '제주특별자치도 서귀포시 중앙로4번길 20', 'https://place.map.kakao.com/611617912', null, null),
  ('906427409', '미띠뽀', '공방', '서귀포시 시내', '미술,공예', '제주특별자치도 서귀포시 장수로 105-1 2층', 'https://place.map.kakao.com/906427409', null, null),
  ('18515578', '게으른 능력자', '공방', '서귀포시 시내', '미술,공예', '제주특별자치도 서귀포시 호근로 110', 'https://place.map.kakao.com/18515578', null, null),
  ('14105289', '섭공방', '공방', '서귀포시 시내', '미술,공예', '제주특별자치도 서귀포시 이중섭로 26-1', 'https://place.map.kakao.com/14105289', null, null),
  ('2116133100', '낭공작소', '공방', '서귀포시 시내', '목공예', '제주특별자치도 서귀포시 서홍로 81 1층', 'https://place.map.kakao.com/2116133100', null, null),
  ('368114076', '선미갈옷', '공방', '서귀포시 시내', '미술,공예', '제주특별자치도 서귀포시 중정로91번길 14 1층', 'https://place.map.kakao.com/368114076', null, null),
  ('1080417378', '꽃보라스튜디오', '공방', '서귀포시 시내', '미술,공예', '제주특별자치도 서귀포시 동홍로 232-5 상가 1층 102호', 'https://place.map.kakao.com/1080417378', null, null),
  ('1961303799', '숲속나무공방갤러리', '공방', '서귀포시 시내', '미술,공예', '제주특별자치도 서귀포시 중정로91번길 35 1층', 'https://place.map.kakao.com/1961303799', null, null),
  ('1297670395', '달도자기공방', '공방', '서귀포시 시내', '도자기,도예촌', '제주특별자치도 서귀포시 동홍로 381 1층', 'https://place.map.kakao.com/1297670395', null, null),
  ('284543930', '사람씨네공방', '공방', '서귀포시 시내', '도자기', '제주특별자치도 서귀포시 신서귀로76번길 50 지층', 'https://place.map.kakao.com/284543930', null, null),
  ('183714501', '손바닥도자기', '공방', '서귀포시 시내', '도자기', '제주특별자치도 서귀포시 말질로161번길 7-5', 'https://place.map.kakao.com/183714501', null, null),
  ('1905410871', '시인의공방', '공방', '서귀포시 시내', '미술,공예', '제주특별자치도 서귀포시 동홍중앙로7번길 10', 'https://place.map.kakao.com/1905410871', null, null),
  ('1589811356', '벨집', '공방', '서귀포시 안덕면', '도자기', '제주특별자치도 서귀포시 안덕면 일주서로 1717', 'https://place.map.kakao.com/1589811356', null, null),
  ('914306488', '굿이너프데이', '공방', '서귀포시 안덕면', '미술,공예', '제주특별자치도 서귀포시 안덕면 난드르로36번길 5', 'https://place.map.kakao.com/914306488', null, null),
  ('1809772389', '곱뜨락아띠', '공방', '서귀포시 안덕면', '미술,공예', '제주특별자치도 서귀포시 안덕면 사계중앙로3번길 22', 'https://place.map.kakao.com/1809772389', null, null),
  ('66808635', '더그린박스', '공방', '서귀포시 안덕면', '미술,공예', '제주특별자치도 서귀포시 안덕면 사계북로 192 몬트마레 B동 102호', 'https://place.map.kakao.com/66808635', null, null),
  ('12436827', '더온도자기공방', '공방', '서귀포시 안덕면', '도자기', '제주특별자치도 서귀포시 안덕면 일주서로 1613-54 1층', 'https://place.map.kakao.com/12436827', null, null),
  ('1342709545', '청련화수', '공방', '서귀포시 안덕면', '목공예', '제주특별자치도 서귀포시 안덕면 사계로114번길 32 1층', 'https://place.map.kakao.com/1342709545', null, null),
  ('1540019253', '향기다움제주', '공방', '서귀포시 표선면', '미술,공예', '제주특별자치도 서귀포시 표선면 표선관정로 10', 'https://place.map.kakao.com/1540019253', null, null),
  ('1964954537', '고래상점 제주', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 세화14길 9', 'https://place.map.kakao.com/1964954537', null, null),
  ('331637387', '담다', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 평대7길 20-1 1층', 'https://place.map.kakao.com/331637387', null, null),
  ('326188339', '가죽공방윤미어스', '공방', '제주시 구좌읍', '가죽공예', '제주특별자치도 제주시 구좌읍 세화합전2길 10-8 A동 1층 102호', 'https://place.map.kakao.com/326188339', null, null),
  ('1222720225', '무아몽', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 일주동로 2590 2층', 'https://place.map.kakao.com/1222720225', null, null),
  ('632286564', '비즈마마', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 중산간동로 2274', 'https://place.map.kakao.com/632286564', null, null),
  ('609861063', '요망진제주 월정점', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 월정7길 47', 'https://place.map.kakao.com/609861063', null, null),
  ('32654288', '클레이', '공방', '제주시 구좌읍', '도자기', '제주특별자치도 제주시 구좌읍 계룡길 46', 'https://place.map.kakao.com/32654288', null, null),
  ('2006781555', '사슴공방', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 구좌로 51 3층', 'https://place.map.kakao.com/2006781555', null, null),
  ('755372057', '라이크더윈드', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 한동로 94 1층', 'https://place.map.kakao.com/755372057', null, null),
  ('224645379', '녹다', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 구좌로 34 2층 202호', 'https://place.map.kakao.com/224645379', null, null),
  ('1205895080', '수작보자기', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 구좌로 62', 'https://place.map.kakao.com/1205895080', null, null),
  ('199066044', '문결925', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 월정3길 52', 'https://place.map.kakao.com/199066044', null, null),
  ('1948785903', '제주공방', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 덕평로 8-240 글로리아힐스 102동', 'https://place.map.kakao.com/1948785903', null, null),
  ('643158429', '나무로제주목공방', '공방', '제주시 구좌읍', '목공예', '제주특별자치도 제주시 구좌읍 평대9길 13', 'https://place.map.kakao.com/643158429', null, null),
  ('1580280823', '오드리틀띵', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 대수길 9', 'https://place.map.kakao.com/1580280823', null, null),
  ('1312296319', '모니카웍스', '공방', '제주시 구좌읍', '목공예', '제주특별자치도 제주시 구좌읍 김녕로2길 20', 'https://place.map.kakao.com/1312296319', null, null),
  ('743542102', '디퓨제이', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 충렬로 141-2', 'https://place.map.kakao.com/743542102', null, null),
  ('1288323569', '더그림 인 제주', '공방', '제주시 구좌읍', '목공예', '제주특별자치도 제주시 구좌읍 하도7길 25-4 2층', 'https://place.map.kakao.com/1288323569', null, null),
  ('758246564', '페이퍼공작소', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 해맞이해안로 1446', 'https://place.map.kakao.com/758246564', null, null),
  ('1789938605', '세라믹스튜디오 김녕', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 선유로 33-8', 'https://place.map.kakao.com/1789938605', null, null),
  ('1697488742', '타라스와티', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 구좌로 52', 'https://place.map.kakao.com/1697488742', null, null),
  ('499718503', '자연온실', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 종달논길 54', 'https://place.map.kakao.com/499718503', null, null),
  ('1542090721', '연이네다락방', '공방', '제주시 구좌읍', '전통공예', '제주특별자치도 제주시 구좌읍 동복로 56-3', 'https://place.map.kakao.com/1542090721', null, null),
  ('1445057332', '봉스믹스', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 상도로1길 34', 'https://place.map.kakao.com/1445057332', null, null),
  ('1616072313', '트멍', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 해맞이해안로 804', 'https://place.map.kakao.com/1616072313', null, null),
  ('104043063', '일상예술가의 집', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 세화12길 1 3층', 'https://place.map.kakao.com/104043063', null, null),
  ('1053240220', '아프리카창작소', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 한동로3길 26-4', 'https://place.map.kakao.com/1053240220', null, null),
  ('84587248', '리나공방', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 선유로 215', 'https://place.map.kakao.com/84587248', null, null),
  ('1019710955', '초록지붕앤', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 월정1길 58 돔 2동', 'https://place.map.kakao.com/1019710955', null, null),
  ('325362698', '꽃길만샵', '공방', '제주시 구좌읍', '미술,공예', '제주특별자치도 제주시 구좌읍 월정1길 58', 'https://place.map.kakao.com/325362698', null, null),
  ('1676372678', '타라공방', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 비월남길 7 지하상가', 'https://place.map.kakao.com/1676372678', null, null),
  ('238924036', '언제나 소소', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 남광로 11 1층', 'https://place.map.kakao.com/238924036', null, null),
  ('1514043284', '제주유리삼촌', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 1100로 3047 1층 3호', 'https://place.map.kakao.com/1514043284', null, null),
  ('1788938617', '반지마을 제주1호점', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 월성로4길 17 3층', 'https://place.map.kakao.com/1788938617', null, null),
  ('1974769583', '무드랜드', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 월랑북3길 16-5 1층', 'https://place.map.kakao.com/1974769583', null, null),
  ('2050735124', '소잉팩토리 제주점', '공방', '제주시 시내', '수예,자수', '제주특별자치도 제주시 박성내동길 49 1층 103호', 'https://place.map.kakao.com/2050735124', null, null),
  ('809679037', '모아이', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 동문로16길 5 1층', 'https://place.map.kakao.com/809679037', null, null),
  ('1253887391', '에땅블루 제주', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 연북로 254-12', 'https://place.map.kakao.com/1253887391', null, null),
  ('283925532', '벨로스페이스', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 다랑곶6길 19 1층', 'https://place.map.kakao.com/283925532', null, null),
  ('375601779', '모들담 제주담', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 월랑북길 33', 'https://place.map.kakao.com/375601779', null, null),
  ('1330940290', '어코드제주', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 서해안로 342', 'https://place.map.kakao.com/1330940290', null, null),
  ('408296567', '멜로우니스 향수공방', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 중앙로19길 29 1층 101호', 'https://place.map.kakao.com/408296567', null, null),
  ('523748886', '수에룬', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 연삼로 465 1층', 'https://place.map.kakao.com/523748886', null, null),
  ('419446965', '땀손', '공방', '제주시 시내', '도자기', '제주특별자치도 제주시 금천길 15-17', 'https://place.map.kakao.com/419446965', null, null),
  ('1311437855', '메모아', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 대원길 49 C동 1층', 'https://place.map.kakao.com/1311437855', null, null),
  ('1913488847', '무료히', '공방', '제주시 시내', '도자기', '제주특별자치도 제주시 관덕로8길 35 1층', 'https://place.map.kakao.com/1913488847', null, null),
  ('719265213', '이타프로젝트', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 금월길 15-2 2층', 'https://place.map.kakao.com/719265213', null, null),
  ('1980120077', '레트르스튜디오', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 노형1길 37 1층 101호', 'https://place.map.kakao.com/1980120077', null, null),
  ('1849222035', '리노바도자공방', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 천수동로 49 1층', 'https://place.map.kakao.com/1849222035', null, null),
  ('100326070', '도토리캐리커쳐 제주2호점', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 관덕로11길 15 1층', 'https://place.map.kakao.com/100326070', null, null),
  ('2054873537', '점즈', '공방', '제주시 시내', '도자기', '제주특별자치도 제주시 신비마을1길 54 1층', 'https://place.map.kakao.com/2054873537', null, null),
  ('491759672', '소일섬포터리', '공방', '제주시 시내', '도자기', '제주특별자치도 제주시 구남동4길 59-7 1층', 'https://place.map.kakao.com/491759672', null, null),
  ('546045601', '바티', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 연북로 605', 'https://place.map.kakao.com/546045601', null, null),
  ('123739191', '칸테도예', '공방', '제주시 시내', '도자기', '제주특별자치도 제주시 동광로6길 33-1 1층', 'https://place.map.kakao.com/123739191', null, null),
  ('1628539821', '그린데이', '공방', '제주시 시내', '도자기', '제주특별자치도 제주시 아연로 235-2', 'https://place.map.kakao.com/1628539821', null, null),
  ('1879061029', '달토록', '공방', '제주시 시내', '도자기', '제주특별자치도 제주시 도남로7길 44 4층', 'https://place.map.kakao.com/1879061029', null, null),
  ('1129377473', '조앤홈', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 인다13길 61 1층', 'https://place.map.kakao.com/1129377473', null, null),
  ('33111453', '바람담은도자기 바담공방', '공방', '제주시 시내', '도자기', '제주특별자치도 제주시 억삼길 35-57 나동 1층', 'https://place.map.kakao.com/33111453', null, null),
  ('325915892', '데스틴', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 중앙로 183 2층', 'https://place.map.kakao.com/325915892', null, null),
  ('563615301', '아코에공방', '공방', '제주시 시내', '수예,자수', '제주특별자치도 제주시 고마로13길 32 1층', 'https://place.map.kakao.com/563615301', null, null),
  ('1976220502', '흙빚는공방', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 서광로11길 44 1층', 'https://place.map.kakao.com/1976220502', null, null),
  ('275307982', '두두집', '공방', '제주시 시내', '도자기', '제주특별자치도 제주시 거북새미길 205-1', 'https://place.map.kakao.com/275307982', null, null),
  ('80432066', '뜨개생활', '공방', '제주시 시내', '수예,자수', '제주특별자치도 제주시 청사로1길 16', 'https://place.map.kakao.com/80432066', null, null),
  ('409833031', '가인아트센터', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 금월길 15-2', 'https://place.map.kakao.com/409833031', null, null),
  ('1141384512', '프레임K', '공방', '제주시 시내', '액자,표구', '제주특별자치도 제주시 인다4길 16 1층', 'https://place.map.kakao.com/1141384512', null, null),
  ('593858360', '제주물레집', '공방', '제주시 시내', '도자기', '제주특별자치도 제주시 오등13길 54-3 2층', 'https://place.map.kakao.com/593858360', null, null),
  ('7893484', '백제표구아트갤러리', '공방', '제주시 시내', '액자,표구', '제주특별자치도 제주시 성지로 73', 'https://place.map.kakao.com/7893484', null, null),
  ('26885580', '아코하루', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 매촌2길 80', 'https://place.map.kakao.com/26885580', null, null),
  ('755003142', '자기도자기', '공방', '제주시 시내', '도자기', '제주특별자치도 제주시 남성로 164-1 1층', 'https://place.map.kakao.com/755003142', null, null),
  ('1778003439', '제주반지만들기', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 오광로 173 1층', 'https://place.map.kakao.com/1778003439', null, null),
  ('1249443358', '반지여행 제주노형점', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 원노형5길 7 1층', 'https://place.map.kakao.com/1249443358', null, null),
  ('457552847', '에네프 아틀리에', '공방', '제주시 시내', '미술,공예', '제주특별자치도 제주시 구남동1길 2 태홍오피스텔 206호', 'https://place.map.kakao.com/457552847', null, null),
  ('1202042108', '제주도랑토예랑', '공방', '제주시 애월읍', '도자기', '제주특별자치도 제주시 애월읍 고하상로 104', 'https://place.map.kakao.com/1202042108', null, null),
  ('132376948', '제주그림애월화실', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 하소로 684-6', 'https://place.map.kakao.com/132376948', null, null),
  ('1246439581', '도토리캐리커쳐 제주점', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 애월로 11 1동 1층', 'https://place.map.kakao.com/1246439581', null, null),
  ('1373673567', '몸냥공작소', '공방', '제주시 애월읍', '수예,자수', '제주특별자치도 제주시 애월읍 하소로 594 다동', 'https://place.map.kakao.com/1373673567', null, null),
  ('686309511', '소록소록', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 번대동길 48', 'https://place.map.kakao.com/686309511', null, null),
  ('1655072361', '베세클', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 유수암로 110', 'https://place.map.kakao.com/1655072361', null, null),
  ('231671928', '봄의손메', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 하가로1길 13', 'https://place.map.kakao.com/231671928', null, null),
  ('697074874', '귤빛정원', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 애월원당길 101', 'https://place.map.kakao.com/697074874', null, null),
  ('2109674578', '바다나무목공방', '공방', '제주시 애월읍', '목공예', '제주특별자치도 제주시 애월읍 중엄1길 37-5 1층', 'https://place.map.kakao.com/2109674578', null, null),
  ('1591430769', '리사네 마트료시카', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 유수암로 138 1층', 'https://place.map.kakao.com/1591430769', null, null),
  ('1115831171', '나무&', '공방', '제주시 애월읍', '목공예', '제주특별자치도 제주시 애월읍 평화로 2289-17', 'https://place.map.kakao.com/1115831171', null, null),
  ('1329941157', '구엄공방', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 일주서로 6813-9', 'https://place.map.kakao.com/1329941157', null, null),
  ('217976531', '제주푸른바다캔들', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 애월로 125 1층', 'https://place.map.kakao.com/217976531', null, null),
  ('266559605', '라온제나제주', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 하귀2길 11-10 1층', 'https://place.map.kakao.com/266559605', null, null),
  ('398891006', 'ID아틀리에', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 광성로 269 2층', 'https://place.map.kakao.com/398891006', null, null),
  ('1255034075', '맘살레 재봉틀공방', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 중산간서로 5636 2층', 'https://place.map.kakao.com/1255034075', null, null),
  ('1058218245', '파란마음도예공방', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 세비데미길 90', 'https://place.map.kakao.com/1058218245', null, null),
  ('1045449584', '바바목공방', '공방', '제주시 애월읍', '목공예', '제주특별자치도 제주시 애월읍 곽봉로 46 1층', 'https://place.map.kakao.com/1045449584', null, null),
  ('1641258316', '모모공방상점', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 납읍로2길 34', 'https://place.map.kakao.com/1641258316', null, null),
  ('1984631668', '공방노아', '공방', '제주시 애월읍', '도자기', '제주특별자치도 제주시 애월읍 번대동2길 24-17', 'https://place.map.kakao.com/1984631668', null, null),
  ('991205285', '올소울즈 드로잉랩', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 하귀동남3길 47 1층', 'https://place.map.kakao.com/991205285', null, null),
  ('855998476', '도레아 뜨개 공방', '공방', '제주시 애월읍', '수예,자수', '제주특별자치도 제주시 애월읍 하소로 5', 'https://place.map.kakao.com/855998476', null, null),
  ('9402759', '제주요', '공방', '제주시 애월읍', '도자기', '제주특별자치도 제주시 애월읍 평화로 2847', 'https://place.map.kakao.com/9402759', null, null),
  ('1691653362', '제주별작업실', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 항몽로 158 상가동', 'https://place.map.kakao.com/1691653362', null, null),
  ('1405969190', '모랑큼이랑', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 고내동길 19 301동', 'https://place.map.kakao.com/1405969190', null, null),
  ('1716504341', '라탄아리', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 상귀서길 50 1층', 'https://place.map.kakao.com/1716504341', null, null),
  ('9121775', '산하도예', '공방', '제주시 애월읍', '도자기', '제주특별자치도 제주시 애월읍 평화로 2157', 'https://place.map.kakao.com/9121775', null, null),
  ('1924610564', '미니세라', '공방', '제주시 애월읍', '도자기', '제주특별자치도 제주시 애월읍 장전로 82 1층 2호', 'https://place.map.kakao.com/1924610564', null, null),
  ('724965656', '아이인', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 가문동길 57', 'https://place.map.kakao.com/724965656', null, null),
  ('1563489390', '캔들속제주', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 애월로1길 26-4', 'https://place.map.kakao.com/1563489390', null, null),
  ('28234666', '도예공방 루이', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 유수암리 1042-16', 'https://place.map.kakao.com/28234666', null, null),
  ('1434976512', '바비돌하우스', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 하광로 216', 'https://place.map.kakao.com/1434976512', null, null),
  ('1422910785', '네모나라목공교실', '공방', '제주시 애월읍', '목공예', '제주특별자치도 제주시 애월읍 가문동상4길 47', 'https://place.map.kakao.com/1422910785', null, null),
  ('1577507084', '이리데슨트 제주', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 납읍로 82', 'https://place.map.kakao.com/1577507084', null, null),
  ('2091571126', '제이드세라믹 by C.221', '공방', '제주시 애월읍', '도자기', '제주특별자치도 제주시 애월읍 광령중길 133-3 2층', 'https://place.map.kakao.com/2091571126', null, null),
  ('1148693299', '꽃구름공방', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 수산4길 11', 'https://place.map.kakao.com/1148693299', null, null),
  ('93574031', '제주담다', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 수산2길 10-3', 'https://place.map.kakao.com/93574031', null, null),
  ('452088522', '놀다그리다', '공방', '제주시 애월읍', '미술,공예', '제주특별자치도 제주시 애월읍 상가북6길 7 1층', 'https://place.map.kakao.com/452088522', null, null),
  ('2067497432', '아틀리에세난', '공방', '제주시 조천읍', '도자기', '제주특별자치도 제주시 조천읍 중산간동로 883-31', 'https://place.map.kakao.com/2067497432', null, null),
  ('690654257', '발삼향수공방', '공방', '제주시 조천읍', '향수', '제주특별자치도 제주시 조천읍 함대로 59 1층', 'https://place.map.kakao.com/690654257', null, null),
  ('1325537845', '이안도자공방', '공방', '제주시 조천읍', '도자기', '제주특별자치도 제주시 조천읍 미래로 2-60 1층', 'https://place.map.kakao.com/1325537845', null, null),
  ('1040411567', '빛감공방소품샵', '공방', '제주시 조천읍', '미술,공예', '제주특별자치도 제주시 조천읍 북촌12길 2 2층', 'https://place.map.kakao.com/1040411567', null, null),
  ('1371562218', '소낭', '공방', '제주시 조천읍', '미술,공예', '제주특별자치도 제주시 조천읍 선흘남2길 30 2동', 'https://place.map.kakao.com/1371562218', null, null),
  ('1200591438', '선흘그림작업장', '공방', '제주시 조천읍', '미술,공예', '제주특별자치도 제주시 조천읍 중산간동로 1290', 'https://place.map.kakao.com/1200591438', null, null),
  ('1623353258', '레몬트리공방', '공방', '제주시 조천읍', '향수', '제주특별자치도 제주시 조천읍 신북로 92-1 1층', 'https://place.map.kakao.com/1623353258', null, null),
  ('618226388', '제주향수공방코드', '공방', '제주시 조천읍', '향수', '제주특별자치도 제주시 조천읍 조천우회로 401 1동 1층 103호', 'https://place.map.kakao.com/618226388', null, null),
  ('157429330', '연원도예공방', '공방', '제주시 조천읍', '도자기', '제주특별자치도 제주시 조천읍 함덕남4길 131 1층', 'https://place.map.kakao.com/157429330', null, null),
  ('1559149049', '하늘바다도예공방', '공방', '제주시 한경면', '도자기', '제주특별자치도 제주시 한경면 용수길 149-9', 'https://place.map.kakao.com/1559149049', null, null),
  ('712424587', '글라글라스', '공방', '제주시 한경면', '미술,공예', '제주특별자치도 제주시 한경면 녹차분재로 564', 'https://place.map.kakao.com/712424587', null, null),
  ('1698428766', '병만랜드&공방', '공방', '제주시 한경면', '목공예', '제주특별자치도 제주시 한경면 녹차분재로 600-3', 'https://place.map.kakao.com/1698428766', null, null),
  ('2042669620', '세컨드찬스공방', '공방', '제주시 한경면', '미술,공예', '제주특별자치도 제주시 한경면 판포중2길 7-3', 'https://place.map.kakao.com/2042669620', null, null),
  ('1294367656', '반지공방아뜰리에호수제주', '공방', '제주시 한림읍', '보석,귀금속', '제주특별자치도 제주시 한림읍 협재1길 55-9', 'https://place.map.kakao.com/1294367656', null, null),
  ('1259089054', '재주도좋아', '공방', '제주시 한림읍', '미술,공예', '제주특별자치도 제주시 한림읍 귀덕6길 192', 'https://place.map.kakao.com/1259089054', null, null),
  ('1478852553', '핸즈웍스', '공방', '제주시 한림읍', '미술,공예', '제주특별자치도 제주시 한림읍 귀덕로 78 1층', 'https://place.map.kakao.com/1478852553', null, null),
  ('1858949881', '아끈공방', '공방', '제주시 한림읍', '도자기', '제주특별자치도 제주시 한림읍 귀덕5길 33 104호', 'https://place.map.kakao.com/1858949881', null, null),
  ('26781918', '사진말전문갤러리 마음빛그리미', '전시', '서귀포시 남원읍', '화랑', '제주특별자치도 서귀포시 남원읍 위미해안로 106', 'https://place.map.kakao.com/26781918', null, null),
  ('2018038903', '바람섬갤러리', '전시', '서귀포시 남원읍', '미술관', '제주특별자치도 서귀포시 남원읍 공천포로 25', 'https://place.map.kakao.com/2018038903', null, null),
  ('10837593', '제주추사관', '전시', '서귀포시 대정읍', '미술관', '제주특별자치도 서귀포시 대정읍 추사로 44', 'https://place.map.kakao.com/10837593', null, null),
  ('1682547680', '빛의 벙커', '전시', '서귀포시 성산읍', '전시관', '제주특별자치도 서귀포시 성산읍 서성일로1168번길 89-17', 'https://place.map.kakao.com/1682547680', null, '{"one_liner": "옛 통신 벙커 안을 명화 영상으로 채운 몰입형 전시", "atmosphere": "옛 국가기관 통신시설 벙커를 고쳐 만든 공간입니다. 벽과 바닥, 천장 전체에 명화 영상이 비치며, 정해진 자리 없이 걷거나 앉아서 자유롭게 봅니다.", "items": [{"name": "입장권 (성인)", "price": "1만 9천 원 (2026년 트립닷컴 가이드 기준)"}, {"name": "메인 전시 ''반 고흐 – 별이 빛나는 밤''", "price": ""}, {"name": "특별 전시 고갱 ''섬의 부름''", "price": ""}], "stay": "1~2시간 (전체 관람 약 2시간)", "tip": "10:00~18:00 운영에 입장 마감은 17:30이고, 음식·음료는 가지고 들어갈 수 없으며 사진은 플래시를 끄고 찍어야 합니다.", "note": "", "checked_at": "2026-12-01", "sources": [{"title": "빛의 벙커 (트립닷컴 블로그)", "url": "https://kr.trip.com/blog/jejubunker", "date": "2026-05"}]}'::jsonb),
  ('17580245', '유민 아르누보 뮤지엄', '전시', '서귀포시 성산읍', '미술관', '제주특별자치도 서귀포시 성산읍 섭지코지로 107', 'https://place.map.kakao.com/17580245', null, null),
  ('1714909766', '고흐의정원', '전시', '서귀포시 성산읍', '전시관', '제주특별자치도 서귀포시 성산읍 삼달신풍로 132', 'https://place.map.kakao.com/1714909766', null, null),
  ('8222476', '김영갑갤러리두모악', '전시', '서귀포시 성산읍', '미술관', '제주특별자치도 서귀포시 성산읍 삼달로 137', 'https://place.map.kakao.com/8222476', '{"src": "/place-photos/8222476.jpg", "alt": "현무암 돌담에 붙은 김영갑갤러리 두모악 주황색 간판", "credit": "Korea.net / Korean Culture and Information Service", "license": "CC BY-SA 2.0", "source_url": "https://commons.wikimedia.org/wiki/File:KOCIS_Trip_to_Jeju_Island_and_Seoul_(6278663363).jpg"}'::jsonb, null),
  ('265551221', '신화스토리', '전시', '서귀포시 성산읍', '전시관', '제주특별자치도 서귀포시 성산읍 삼달신풍로 126-7', 'https://place.map.kakao.com/265551221', null, null),
  ('1054837517', '자롤로뮤지엄', '전시', '서귀포시 시내', '전시관', '제주특별자치도 서귀포시 중문관광로 227-20', 'https://place.map.kakao.com/1054837517', null, null),
  ('8045145', '이중섭미술관 (휴관중)', '전시', '서귀포시 시내', '미술관', '제주특별자치도 서귀포시 이중섭로 27-3', 'https://place.map.kakao.com/8045145', null, null),
  ('19175660', '왈종미술관', '전시', '서귀포시 시내', '미술관', '제주특별자치도 서귀포시 칠십리로214번길 30', 'https://place.map.kakao.com/19175660', null, null),
  ('8194422', '기당미술관', '전시', '서귀포시 시내', '미술관', '제주특별자치도 서귀포시 남성중로153번길 15', 'https://place.map.kakao.com/8194422', '{"src": "/place-photos/8194422.jpg", "alt": "나무에 둘러싸인 기당미술관 건물과 앞마당 조각", "credit": "Dltjrrb1122", "license": "CC BY-SA 4.0", "source_url": "https://commons.wikimedia.org/wiki/File:%EA%B8%B0%EB%8B%B9%EB%AF%B8%EC%88%A0%EA%B4%80_240727.jpg"}'::jsonb, null),
  ('10507362', '서복전시관', '전시', '서귀포시 시내', '전시관', '제주특별자치도 서귀포시 칠십리로 156-8', 'https://place.map.kakao.com/10507362', null, null),
  ('17809080', '제주국제평화센터', '전시', '서귀포시 시내', '전시관', '제주특별자치도 서귀포시 중문관광로 227-24', 'https://place.map.kakao.com/17809080', null, null),
  ('25757959', '이중섭미술관 창작스튜디오', '전시', '서귀포시 시내', '미술관', '제주특별자치도 서귀포시 이중섭로 33', 'https://place.map.kakao.com/25757959', null, null),
  ('338550535', '루씨쏜아뜰리에', '전시', '서귀포시 시내', '미술관', '제주특별자치도 서귀포시 보목로64번길 138 1층', 'https://place.map.kakao.com/338550535', null, null),
  ('1825329093', '그림포레스트', '전시', '서귀포시 시내', '전시관', '제주특별자치도 서귀포시 중문관광로110번길 32', 'https://place.map.kakao.com/1825329093', null, null),
  ('1924118771', '에이쉘인제주', '전시', '서귀포시 시내', '화랑', '제주특별자치도 서귀포시 하예하동로21번길 14', 'https://place.map.kakao.com/1924118771', null, null),
  ('1501883552', '노지문화답다전시장', '전시', '서귀포시 시내', '전시관', '제주특별자치도 서귀포시 대포동 2499-1', 'https://place.map.kakao.com/1501883552', null, null),
  ('558357487', '갤러리레브', '전시', '서귀포시 시내', '미술관', '제주특별자치도 서귀포시 칠십리로658번길 27-13 2층', 'https://place.map.kakao.com/558357487', null, null),
  ('1449835357', '제주봄미술관', '전시', '서귀포시 시내', '미술관', '제주특별자치도 서귀포시 검은여로130번길 68-12', 'https://place.map.kakao.com/1449835357', null, null),
  ('1837422490', 'ICC제주갤러리', '전시', '서귀포시 시내', '미술관', '제주특별자치도 서귀포시 중문관광로 224', 'https://place.map.kakao.com/1837422490', null, null),
  ('331771319', '갤러리석화', '전시', '서귀포시 시내', '미술관', '제주특별자치도 서귀포시 토평로50번길 9-14', 'https://place.map.kakao.com/331771319', null, null),
  ('1605596856', '갤러리하루', '전시', '서귀포시 시내', '화랑', '제주특별자치도 서귀포시 동문로 25', 'https://place.map.kakao.com/1605596856', null, null),
  ('34061939', '서귀화랑', '전시', '서귀포시 시내', '화랑', '제주특별자치도 서귀포시 중앙로 110-1 1층', 'https://place.map.kakao.com/34061939', null, null),
  ('1519742705', '에디션 알리앙스 제주', '전시', '서귀포시 시내', '화랑', '제주특별자치도 서귀포시 중문관광로72번길 60 5층', 'https://place.map.kakao.com/1519742705', null, null),
  ('1302590039', '리스갤러리', '전시', '서귀포시 시내', '화랑', '제주특별자치도 서귀포시 호근북로62번길 34', 'https://place.map.kakao.com/1302590039', null, null),
  ('360712059', '갤러리시인의공방', '전시', '서귀포시 시내', '화랑', '제주특별자치도 서귀포시 흙담솔로 22', 'https://place.map.kakao.com/360712059', null, null),
  ('1983310487', '담갤러리', '전시', '서귀포시 시내', '화랑', '제주특별자치도 서귀포시 토평로50번길 22', 'https://place.map.kakao.com/1983310487', null, null),
  ('8229205', '포도뮤지엄', '전시', '서귀포시 안덕면', '미술관', '제주특별자치도 서귀포시 안덕면 산록남로 788', 'https://place.map.kakao.com/8229205', '{"src": "/place-photos/8229205.jpg", "alt": "밤에 본 포도뮤지엄 건물 앞모습", "credit": "산호숲", "license": "CC BY-SA 4.0", "source_url": "https://commons.wikimedia.org/wiki/File:PODO-Museum-Exterior-2022.jpg"}'::jsonb, '{"one_liner": "공존과 다양성을 주제로 한 기획전을 여는 안덕 미술관", "atmosphere": "전 지구적 생태, 사람과 자연의 공존, 소외된 사람들의 목소리를 주제로 한 기획전을 엽니다. 2026년 7월 방문 후기는 관람객이 적어 조용히 감상할 수 있었고, 작품의 메시지가 어렵지 않게 다가왔다고 적었습니다.", "items": [{"name": "기획전 (2025.08~2026.08 〈우리 이토록 작은 존재들〉 — 지금 전시는 공식 사이트 확인)", "price": "성인 1만 원 / 청소년·어린이 6천 원 (2026년, 도민 성인 5천 원)"}, {"name": "미디어아트 〈우리는 별의 먼지다〉", "price": ""}, {"name": "1층 카페·기프트숍", "price": ""}], "stay": "후기 작성자는 반나절 머물렀다고 적었습니다", "tip": "매주 화요일에 쉬고 10:00~18:00 운영하며 입장은 17:30에 마감합니다(공식 사이트, 2026년).", "note": "", "checked_at": "2026-12-01", "sources": [{"title": "포도뮤지엄 - ktriptips", "url": "https://www.ktriptips.com/kor/culture/2836855", "date": "2026-11"}, {"title": "포도뮤지엄 공식 홈페이지", "url": "https://www.podomuseum.com", "date": "2026-12"}, {"title": "택시비 3만원이 아깝지 않았던 포도뮤지엄 (브런치)", "url": "https://brunch.co.kr/@dreamnplanner/218", "date": "2026-07"}]}'::jsonb),
  ('453393322', '토은문화공간', '전시', '서귀포시 안덕면', '화랑', '제주특별자치도 서귀포시 안덕면 신화역사로 632 1층', 'https://place.map.kakao.com/453393322', null, null),
  ('268888580', '갤러리S', '전시', '서귀포시 안덕면', '화랑', '제주특별자치도 서귀포시 안덕면 상창서로 23', 'https://place.map.kakao.com/268888580', null, null),
  ('27082388', '수풍석박물관 수뮤지엄', '전시', '서귀포시 안덕면', '미술관', '제주특별자치도 서귀포시 안덕면 산록남로762번길 79', 'https://place.map.kakao.com/27082388', null, null),
  ('662598315', '산방산랜드 모자전시체험관', '전시', '서귀포시 안덕면', '전시관', '제주특별자치도 서귀포시 안덕면 사계남로216번길 52-34', 'https://place.map.kakao.com/662598315', null, null),
  ('371055282', '초이스화실&라운지', '전시', '서귀포시 안덕면', '화랑', '제주특별자치도 서귀포시 안덕면 동광로 153', 'https://place.map.kakao.com/371055282', null, null),
  ('530874196', '갤러리윈저', '전시', '서귀포시 안덕면', '화랑', '제주특별자치도 서귀포시 안덕면 사계북로 78', 'https://place.map.kakao.com/530874196', null, null),
  ('281565048', '아트리트리브', '전시', '서귀포시 안덕면', '화랑', '제주특별자치도 서귀포시 안덕면 화순로 67', 'https://place.map.kakao.com/281565048', null, null),
  ('1021892015', '스튜디오지브리전 인 제주', '전시', '제주시 구좌읍', '전시관', '제주특별자치도 제주시 구좌읍 비자림로 1183', 'https://place.map.kakao.com/1021892015', null, null),
  ('1553343512', '제주어른이집', '전시', '제주시 구좌읍', '문화시설', '제주특별자치도 제주시 구좌읍 김녕로4길 30', 'https://place.map.kakao.com/1553343512', null, null),
  ('1685036602', '월정아트갤러리', '전시', '제주시 구좌읍', '화랑', '제주특별자치도 제주시 구좌읍 해맞이해안로 486 월정에비뉴 2층', 'https://place.map.kakao.com/1685036602', null, null),
  ('1297377100', '스페이스1326', '전시', '제주시 구좌읍', '화랑', '제주특별자치도 제주시 구좌읍 종달로 64', 'https://place.map.kakao.com/1297377100', null, null),
  ('1567229207', '유화랑갤러리유', '전시', '제주시 구좌읍', '화랑', '제주특별자치도 제주시 구좌읍 종달로 42-16', 'https://place.map.kakao.com/1567229207', null, null),
  ('1209632068', '노형수퍼마켙', '전시', '제주시 시내', '전시관', '제주특별자치도 제주시 노형로 89', 'https://place.map.kakao.com/1209632068', null, '{"one_liner": "옛 동네 슈퍼 콘셉트의 대형 미디어아트 테마파크", "atmosphere": "약 4,000㎡ 넓이에 천장이 최대 20m에 이르는 미디어아트 공간입니다. 일상과 비일상이 섞인 공간을 지나며 자신을 찾는다는 이야기를 따라 영상관 5곳을 차례로 돌아봅니다.", "items": [{"name": "입장권 (성인)", "price": "1만 5천 원 (2026년 기준, 도민 2천 원 할인)"}, {"name": "미디어아트 영상관 5곳 (프리쇼·베롱베롱·뭉테구름·와랑와랑·곱을락)", "price": ""}, {"name": "카페 ''노형다방'' 흑백 콘셉트 음료·디저트", "price": ""}, {"name": "기념품샵 ''노형잡화점'' 고유 패턴 굿즈", "price": ""}], "stay": "", "tip": "09:00~19:00 운영에 입장 마감은 18:00이고 연중무휴이며, 제주도민은 2천 원을 할인받습니다.", "note": "", "checked_at": "2026-12-01", "sources": [{"title": "노형수퍼마켙 (ktriptips)", "url": "https://www.ktriptips.com/kor/culture/2740014", "date": "2026-11"}]}'::jsonb),
  ('10801589', '제주도립미술관', '전시', '제주시 시내', '미술관', '제주특별자치도 제주시 1100로 2894-78', 'https://place.map.kakao.com/10801589', null, null),
  ('882483584', '제주문학관', '전시', '제주시 시내', '전시관', '제주특별자치도 제주시 연북로 339 1-4층', 'https://place.map.kakao.com/882483584', null, null),
  ('25811890', '아라리오뮤지엄 탑동시네마', '전시', '제주시 시내', '미술관', '제주특별자치도 제주시 탑동로 14', 'https://place.map.kakao.com/25811890', null, null),
  ('1911579968', '돌담갤러리문화공간', '전시', '제주시 시내', '화랑', '제주특별자치도 제주시 중앙로 58 지하1층', 'https://place.map.kakao.com/1911579968', null, null),
  ('1401434050', '주정공장수용소 4.3역사관', '전시', '제주시 시내', '전시관', '제주특별자치도 제주시 임항로 98', 'https://place.map.kakao.com/1401434050', null, null),
  ('25985380', '아라리오뮤지엄 동문모텔1', '전시', '제주시 시내', '전시관', '제주특별자치도 제주시 산지로 37-5', 'https://place.map.kakao.com/25985380', null, null),
  ('23825742', '심헌갤러리', '전시', '제주시 시내', '화랑', '제주특별자치도 제주시 아란14길 3', 'https://place.map.kakao.com/23825742', null, null),
  ('976218792', '갤러리 세이브', '전시', '제주시 시내', '미술관', '제주특별자치도 제주시 관덕로 36 1층', 'https://place.map.kakao.com/976218792', null, null),
  ('199553400', '제주삼양동유적 전시관', '전시', '제주시 시내', '전시관', '제주특별자치도 제주시 선사로2길 13', 'https://place.map.kakao.com/199553400', null, null),
  ('625980007', '갤러리 이호', '전시', '제주시 시내', '화랑', '제주특별자치도 제주시 백포서3길 12', 'https://place.map.kakao.com/625980007', null, null),
  ('1307005950', '갤러리애플', '전시', '제주시 시내', '화랑', '제주특별자치도 제주시 연북로 399 2층', 'https://place.map.kakao.com/1307005950', null, null),
  ('488614650', '아라갤러리', '전시', '제주시 시내', '화랑', '제주특별자치도 제주시 간월동로 39', 'https://place.map.kakao.com/488614650', null, null),
  ('925456563', '갤러리찔레', '전시', '제주시 시내', '화랑', '제주특별자치도 제주시 전농로 97 지하1층', 'https://place.map.kakao.com/925456563', null, null),
  ('637523462', '담소갤러리', '전시', '제주시 시내', '미술관', '제주특별자치도 제주시 은남4길 22 303호', 'https://place.map.kakao.com/637523462', null, null),
  ('1848413975', '갤러리2중선농원', '전시', '제주시 시내', '미술관', '제주특별자치도 제주시 영평길 269', 'https://place.map.kakao.com/1848413975', null, null),
  ('8927103', '대왕 미술관', '전시', '제주시 시내', '미술관', '제주특별자치도 제주시 공설로5길 14', 'https://place.map.kakao.com/8927103', null, null),
  ('1033195977', '헤수스 수스 미술관', '전시', '제주시 시내', '미술관', '제주특별자치도 제주시 한북로 154', 'https://place.map.kakao.com/1033195977', null, null),
  ('441346085', '예술공감', '전시', '제주시 시내', '미술관', '제주특별자치도 제주시 관덕로 26 1, 2층', 'https://place.map.kakao.com/441346085', null, null),
  ('1113024895', '제주테마조각공원', '전시', '제주시 시내', '미술관', '제주특별자치도 제주시 1100로 2894-72', 'https://place.map.kakao.com/1113024895', null, null),
  ('1443027863', '갤러리레미콘 화북점', '전시', '제주시 시내', '전시관', '제주특별자치도 제주시 거로남8길 21-32', 'https://place.map.kakao.com/1443027863', null, null),
  ('991620828', '아이바가든', '전시', '제주시 애월읍', '전시관', '제주특별자치도 제주시 애월읍 고성남서길 10', 'https://place.map.kakao.com/991620828', null, '{"one_liner": "빛과 영상으로 꾸민 9개 테마의 실내 몰입형 미디어아트관", "atmosphere": "제주에서 가장 큰 규모라고 소개하는 몰입형 미디어아트 전시관입니다. 빛과 영상으로 채운 테마 공간을 지나며 작품 속에 들어간 느낌을 받도록 꾸며져 있고, 실내라 날씨 영향을 받지 않습니다.", "items": [{"name": "입장권 (일반/성인)", "price": "1만 5천 원 (2026년 정보 사이트 기준)"}, {"name": "빛·영상 테마 공간 9곳 관람", "price": ""}], "stay": "", "tip": "09:00~19:00 운영에 입장 마감은 18:00이고 연중무휴입니다. 요금이 바뀔 수 있어 방문 전에 전화로 확인하라고 안내합니다.", "note": "", "checked_at": "2026-12-01", "sources": [{"title": "아이바가든 (ktriptips, 한국관광공사 데이터 기반)", "url": "https://www.ktriptips.com/kor/culture/3005374", "date": "2026-11"}]}'::jsonb),
  ('1508345156', '아르떼뮤지엄 제주', '전시', '제주시 애월읍', '미술관', '제주특별자치도 제주시 애월읍 어림비로 478', 'https://place.map.kakao.com/1508345156', null, '{"one_liner": "옛 공장을 고쳐 만든 제주 자연 주제의 미디어아트관", "atmosphere": "애월의 옛 스피커 공장을 고쳐 만든 약 1,400평 공간으로, 천장이 최대 10m라 웅장한 느낌을 줍니다. 폭포·꽃·바다·숲을 빛과 소리, 향기로 표현했으며 내부가 어둡고 바닥이 비치는 구간이 많습니다.", "items": [{"name": "입장권 (성인)", "price": "1만 7천~1만 8천 원 (2026년 정보 사이트, 표기가 둘로 엇갈림)"}, {"name": "입장권 + 아르떼 카페 음료 1잔 패키지", "price": "2만 원 (트립닷컴 가이드, 게시일 미표기)"}, {"name": "폭포·꽃·바다·숲 미디어아트 존 (16개 전시)", "price": ""}, {"name": "명화를 미디어아트로 다시 그린 전시 존", "price": ""}], "stay": "1~1.5시간, 사진을 많이 찍으면 약 2시간", "tip": "주말·성수기에는 대기가 길어 사전 예약을 권하며, 바닥이 비쳐 굽 낮은 신발이 편하고 퇴장하면 다시 들어갈 수 없습니다.", "note": "", "checked_at": "2026-12-01", "sources": [{"title": "아르떼뮤지엄 제주 (ktriptips)", "url": "https://www.ktriptips.com/kor/tourspot/2714241", "date": "2026-11"}, {"title": "아르떼뮤지엄 제주 (트립닷컴 가이드, 게시일 미표기)", "url": "https://kr.trip.com/guide/attraction/arte-museum-jeju.html", "date": ""}]}'::jsonb),
  ('1292537515', '제주홀릭뮤지엄', '전시', '제주시 애월읍', '전시관', '제주특별자치도 제주시 애월읍 평화로 2835', 'https://place.map.kakao.com/1292537515', null, '{"one_liner": "옛 요양병원을 고쳐 만든 제주 테마 체험형 전시관", "atmosphere": "50년 전에 지은 요양병원을 고쳐 만든 체험형 전시관입니다. 제주를 새롭게 해석한 공간 5곳에서 라이트 미디어아트와 팝업 전시, 놀이 체험을 즐길 수 있습니다.", "items": [{"name": "입장권 (성인)", "price": "1만 2천 원 (2026년 정보 사이트 기준, 20인 이상 단체 2천 원 할인)"}, {"name": "공간 5곳 (제주, 빛으로 말하다 · 상상제주 · 유색유취 · 경험의 자유 · 일상의 비움)", "price": ""}, {"name": "라이트 미디어아트·놀이 체험", "price": ""}], "stay": "약 1시간", "tip": "연중무휴입니다. 운영 시간은 같은 출처 안에서도 표기가 엇갈리니 공식 홈페이지에서 확인하는 것이 좋습니다.", "note": "", "checked_at": "2026-12-01", "sources": [{"title": "제주홀릭뮤지엄 (ktriptips)", "url": "https://www.ktriptips.com/kor/culture/3083715", "date": "2026-04"}]}'::jsonb),
  ('13587591', '로드웨이브', '전시', '제주시 애월읍', '화랑', '제주특별자치도 제주시 애월읍 광령평화3길 18 1층', 'https://place.map.kakao.com/13587591', null, null),
  ('546494031', '예술공간둥근', '전시', '제주시 애월읍', '화랑', '제주특별자치도 제주시 애월읍 상가로1길 18', 'https://place.map.kakao.com/546494031', null, null),
  ('615280910', '갤러리MOOTO', '전시', '제주시 애월읍', '화랑', '제주특별자치도 제주시 애월읍 유수암로 226-12', 'https://place.map.kakao.com/615280910', null, null),
  ('1409898952', '갤러리 밀레플러스', '전시', '제주시 애월읍', '화랑', '제주특별자치도 제주시 애월읍 하귀로 51 3층', 'https://place.map.kakao.com/1409898952', null, null),
  ('1839810941', '가자쿤스트하우스', '전시', '제주시 애월읍', '미술관', '제주특별자치도 제주시 애월읍 유소길 28', 'https://place.map.kakao.com/1839810941', null, null),
  ('501172646', '이너리스', '전시', '제주시 조천읍', '미술관', '제주특별자치도 제주시 조천읍 선교로 264 1층', 'https://place.map.kakao.com/501172646', null, null),
  ('531445637', '돌하르방미술관', '전시', '제주시 조천읍', '미술관', '제주특별자치도 제주시 조천읍 북촌서1길 70', 'https://place.map.kakao.com/531445637', null, null),
  ('8734404', '갓전시관', '전시', '제주시 조천읍', '전시관', '제주특별자치도 제주시 조천읍 남조로 1904', 'https://place.map.kakao.com/8734404', null, null),
  ('20402964', '더갤러리모던', '전시', '제주시 조천읍', '화랑', '제주특별자치도 제주시 조천읍 남조로 1717-36', 'https://place.map.kakao.com/20402964', null, null),
  ('27120091', '오백장군갤러리', '전시', '제주시 조천읍', '전시관', '제주특별자치도 제주시 조천읍 남조로 2023', 'https://place.map.kakao.com/27120091', null, null),
  ('1030595475', '전재현조천산방', '전시', '제주시 조천읍', '미술관', '제주특별자치도 제주시 조천읍 와흘상서1길 14-15', 'https://place.map.kakao.com/1030595475', null, null),
  ('432226197', '뮤지엄라프', '전시', '제주시 조천읍', '전시관', '제주특별자치도 제주시 조천읍 선교로 115-1', 'https://place.map.kakao.com/432226197', null, null),
  ('15786539', '제주현대미술관', '전시', '제주시 한경면', '미술관', '제주특별자치도 제주시 한경면 저지14길 35', 'https://place.map.kakao.com/15786539', null, '{"one_liner": "저지문화예술인마을 안 김흥수 화백 기증작 중심의 공립 미술관", "atmosphere": "중산간 저지리 마을 안에 있어 입구 야자수와 길가 조각, 현무암 사이 들꽃을 지나 들어가는 길이 한적합니다. 실내 전시실을 보고 나면 야외 조각공원과 뜰을 거닐며 쉬어 갈 수 있고, 분관 쪽은 특히 조용하다고 소개됩니다.", "items": [{"name": "입장료(성인, 개인)", "price": "2천 원 (2025~2026년 자료, 문체부·관광정보 사이트 기준)"}, {"name": "김흥수 화백 작품·아카이브 상설전", "price": ""}, {"name": "기획·특별전 (예: 공공수장고 야외전 《강주현: 연결의 비정형》 2025.9~2026.9)", "price": ""}, {"name": "공공수장고·1평 미술관 (현대미술관 티켓으로 함께 관람)", "price": ""}, {"name": "야외 조각공원", "price": ""}], "stay": "", "tip": "매주 월요일과 1월 1일, 설·추석 연휴에 쉬고(월요일이 공휴일이면 다음 평일 휴관), 매표는 관람 종료 30분 전까지이며 주변이 실제 주거지라 예절을 지켜야 합니다.", "note": "", "checked_at": "2026-12-01", "sources": [{"title": "제주현대미술관 (한국관광공사 데이터 기반 관광정보)", "url": "https://www.ktriptips.com/kor/culture/597562", "date": "2026-11"}, {"title": "문화체육관광부 문화행사 - 강주현: 연결의 비정형", "url": "https://www.mcst.go.kr/site/s_culture/culture/cultureView.jsp?pSeq=65441", "date": "2025-09"}, {"title": "브라보마이라이프 저지리 여행 기사", "url": "https://bravo.etoday.co.kr/view/atc_view/18445", "date": "2026-02"}]}'::jsonb),
  ('1360322030', '제주현대미술관 분관', '전시', '제주시 한경면', '미술관', '제주특별자치도 제주시 한경면 저지12길 100 1-2층', 'https://place.map.kakao.com/1360322030', null, null),
  ('12573109', '웃뜨르빛센터', '전시', '제주시 한경면', '전시관', '제주특별자치도 제주시 한경면 연명로 348', 'https://place.map.kakao.com/12573109', null, null),
  ('27400232', '제주도립김창열미술관', '전시', '제주시 한림읍', '미술관', '제주특별자치도 제주시 한림읍 용금로 883-5', 'https://place.map.kakao.com/27400232', null, '{"one_liner": "''물방울 화가'' 김창열의 작품을 모은 도립 미술관", "atmosphere": "김창열이 기증한 작품 220점을 바탕으로 세운 미술관입니다. 홍재승 건축가가 설계했으며, 위에서 보면 큰 상자 모양 건물 8개가 가운데 마당을 둘러싼 모습입니다.", "items": [{"name": "김창열 물방울 회화 소장품", "price": "성인 2천 원 / 청소년·군인 1천 원 / 어린이 5백 원 (2026년)"}], "stay": "", "tip": "매주 월요일에 쉬고, 7~9월은 19:00까지 엽니다. 입장은 문 닫기 30분 전에 마감합니다.", "note": "", "checked_at": "2026-12-01", "sources": [{"title": "제주도립김창열미술관 - ktriptips", "url": "https://www.ktriptips.com/kor/culture/2713583", "date": "2026-11"}, {"title": "파리의 화가 김창열 - 문화체육관광부 문화포털", "url": "https://www.mcst.go.kr/kor/s_culture/culture/cultureView.jsp?pSeq=75942", "date": "2026-06"}]}'::jsonb),
  ('268167132', '유동룡미술관', '전시', '제주시 한림읍', '미술관', '제주특별자치도 제주시 한림읍 용금로 906-10', 'https://place.map.kakao.com/268167132', null, '{"one_liner": "건축가 이타미 준(유동룡)의 건축 세계를 담은 저지리 미술관", "atmosphere": "건축가 이타미 준의 딸 유이화가 제주의 자연과 기후를 살려 설계한 조용한 미술관입니다. 2층 전시실 세 곳에서 그의 건축 작업을 보고, 1층 서재와 차 라운지에서 쉴 수 있습니다. 향·음악·차를 함께 즐기는 관람으로 소개됩니다.", "items": [{"name": "이타미 준 건축 전시", "price": "성인 2만 6천 원 / 청소년 1만 8천 원 (2026년, 도민 성인 2만 원)"}, {"name": "전시 관람객 대상 시그니처 차(개관 당시)", "price": ""}, {"name": "아트숍: 건축 드로잉 판화, 가구, 책, 기념품", "price": ""}], "stay": "", "tip": "매주 월요일과 1월 1일에 쉬고, 10:00~18:00 운영하며 입장은 17:00에 마감합니다.", "note": "", "checked_at": "2026-12-01", "sources": [{"title": "유동룡 미술관 - ktriptips", "url": "https://www.ktriptips.com/kor/culture/2933508", "date": "2026-11"}, {"title": "바람의 건축가를 만나다… 저지마을에 유동룡미술관 (서울신문)", "url": "https://seoul.co.kr/news/2022/12/06/20221206500155", "date": "2022-12"}]}'::jsonb),
  ('179580736', '청유갤러리', '전시', '제주시 한림읍', '화랑', '제주특별자치도 제주시 한림읍 금악목장길 2', 'https://place.map.kakao.com/179580736', null, null),
  ('411431877', '검은집예술문화공간', '전시', '제주시 한림읍', '미술관', '제주특별자치도 제주시 한림읍 협재남6길 78-8', 'https://place.map.kakao.com/411431877', null, null)
on conflict (id) do update set
  name = excluded.name, category = excluded.category, area = excluded.area,
  kakao_category = excluded.kakao_category, address = excluded.address, kakao_url = excluded.kakao_url,
  photo = excluded.photo, details = excluded.details, updated_at = now();

