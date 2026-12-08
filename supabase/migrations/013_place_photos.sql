-- 013_place_photos.sql — 실제 가게(places)의 공개 사진(photo) 칸 채우기
-- Supabase 대시보드 > SQL Editor 에서 실행합니다. (여러 번 실행해도 안전)
-- research/build_places.py 가 research/place_photos.json 으로 만든 파일입니다. 손으로 고치지 마세요.
--
-- 위키미디어 공용(CC) 사진과 TourAPI(한국관광공사, 공공누리 제1 · 3유형) 사진입니다. 출처는 docs/photo-credits.md.

-- 사진 51곳
update public.places as p set photo = v.photo, updated_at = now()
from (values
  ('10507362', '{"src": "/place-photos/10507362.jpg", "alt": "기와지붕을 얹은 서복전시관 건물", "credit": "한국관광공사", "license": "KOGL Type 1", "source_url": "https://tong.visitkorea.or.kr/cms/resource/84/4113484_image2_1.JPG"}'::jsonb),
  ('10801589', '{"src": "/place-photos/10801589.jpg", "alt": "물에 비친 제주도립미술관 입구와 조형물", "credit": "한국관광공사", "license": "KOGL Type 1", "source_url": "https://tong.visitkorea.or.kr/cms/resource/20/4098420_image2_1.JPG"}'::jsonb),
  ('1082720352', '{"src": "/place-photos/1082720352.jpg", "alt": "자갈 마당 뒤 오르머 2층 건물", "credit": "한국관광공사", "license": "KOGL Type 1", "source_url": "https://tong.visitkorea.or.kr/cms/resource/42/4093342_image2_1.jpg"}'::jsonb),
  ('10837593', '{"src": "/place-photos/10837593.jpg", "alt": "잔디밭 너머 길게 누운 제주추사관 건물", "credit": "한국관광공사", "license": "KOGL Type 1", "source_url": "https://tong.visitkorea.or.kr/cms/resource/38/4114738_image2_1.jpg"}'::jsonb),
  ('1175638899', '{"src": "/place-photos/1175638899.jpg", "alt": "말린 꽃과 소품이 놓인 메르시제주소품샵 나무 탁자", "credit": "한국관광공사", "license": "KOGL Type 1", "source_url": "https://tong.visitkorea.or.kr/cms/resource/09/3545109_image2_1.jpg"}'::jsonb),
  ('1178939034', '{"src": "/place-photos/1178939034.png", "alt": "저녁 하늘 아래 불 켜진 취다선 리조트 건물", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/59/3520459_image2_1.png"}'::jsonb),
  ('1209632068', '{"src": "/place-photos/1209632068.jpg", "alt": "검은 둥근 건물의 노형수퍼마켙 앞 잔디밭", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/82/3350682_image2_1.jpg"}'::jsonb),
  ('1259089054', '{"src": "/place-photos/1259089054.jpg", "alt": "유리병이 줄지어 놓인 재주도좋아 작업실", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/42/3539042_image2_1.jpg"}'::jsonb),
  ('12976854', '{"src": "/place-photos/12976854.jpg", "alt": "간판 불이 켜진 호성이네빛나는선물가게 매장 앞", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/74/4045274_image2_1.jpg"}'::jsonb),
  ('1330940290', '{"src": "/place-photos/1330940290.jpg", "alt": "흰 외벽에 유리문이 있는 어코드제주 공방 앞모습", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/00/4024300_image2_1.jpeg"}'::jsonb),
  ('1401434050', '{"src": "/place-photos/1401434050.jpg", "alt": "녹슨 철판 외벽의 주정공장수용소 4·3역사관", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/06/3386706_image2_1.jpg"}'::jsonb),
  ('144933835', '{"src": "/place-photos/144933835.png", "alt": "밤에 불 켜진 모이소 가게 입구", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/38/3591238_image2_1.png"}'::jsonb),
  ('15786539', '{"src": "/place-photos/15786539.jpg", "alt": "제주현대미술관 간판과 숲길", "credit": "한국관광공사", "license": "KOGL Type 1", "source_url": "https://tong.visitkorea.or.kr/cms/resource/78/4088678_image2_1.jpg"}'::jsonb),
  ('1591812165', '{"src": "/place-photos/1591812165.jpg", "alt": "시간여행자의집이 있는 분홍 지붕 크리스마스박물관 건물", "credit": "한국관광공사", "license": "KOGL Type 1", "source_url": "https://tong.visitkorea.or.kr/cms/resource/82/3548182_image2_1.jpg"}'::jsonb),
  ('1598497849', '{"src": "/place-photos/1598497849.jpg", "alt": "산타스토어가 있는 분홍 지붕 크리스마스박물관 건물", "credit": "한국관광공사", "license": "KOGL Type 1", "source_url": "https://tong.visitkorea.or.kr/cms/resource/82/3548182_image2_1.jpg"}'::jsonb),
  ('1618445330', '{"src": "/place-photos/1618445330.jpg", "alt": "꼬마전구가 걸린 헬로제주 가게 앞", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/02/4030502_image2_1.jpg"}'::jsonb),
  ('1672269995', '{"src": "/place-photos/1672269995.jpg", "alt": "나무와 잔디에 둘러싸인 소길별하 건물", "credit": "한국관광공사", "license": "KOGL Type 1", "source_url": "https://tong.visitkorea.or.kr/cms/resource/24/4074824_image2_1.jpg"}'::jsonb),
  ('1682547680', '{"src": "/place-photos/1682547680.jpg", "alt": "벙커 벽에 낸 빛의 벙커 입구", "credit": "한국관광공사", "license": "KOGL Type 1", "source_url": "https://tong.visitkorea.or.kr/cms/resource/08/3548808_image2_1.jpg"}'::jsonb),
  ('17580245', '{"src": "/place-photos/17580245.jpg", "alt": "노출 콘크리트 벽과 안내판이 선 유민 아르누보 뮤지엄 입구", "credit": "한국관광공사", "license": "KOGL Type 1", "source_url": "https://tong.visitkorea.or.kr/cms/resource/11/3548711_image2_1.jpg"}'::jsonb),
  ('1788852164', '{"src": "/place-photos/1788852164.jpg", "alt": "노란 간판의 귤귤스토어 애월점 가게 앞", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/99/4022599_image2_1.jpeg"}'::jsonb),
  ('1795461597', '{"src": "/place-photos/1795461597.jpg", "alt": "옷과 모자, 소품이 진열된 소랑아시 매장 안", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/40/4002240_image2_1.jpg"}'::jsonb),
  ('1818657562', '{"src": "/place-photos/1818657562.jpg", "alt": "분홍 창틀이 있는 제스토리 가게 앞모습", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/04/3579104_image2_1.jpg"}'::jsonb),
  ('1831871357', '{"src": "/place-photos/1831871357.jpg", "alt": "돌하르방이 선 제주 오라쇼핑 입구", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/80/4024480_image2_1.jpeg"}'::jsonb),
  ('1837422490', '{"src": "/place-photos/1837422490.jpg", "alt": "ICC제주갤러리가 있는 제주국제컨벤션센터 야경", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/10/3582910_image2_1.jpg"}'::jsonb),
  ('19175660', '{"src": "/place-photos/19175660.jpg", "alt": "벽돌로 둥글게 쌓은 왈종미술관 건물", "credit": "한국관광공사", "license": "KOGL Type 1", "source_url": "https://tong.visitkorea.or.kr/cms/resource/93/3548093_image2_1.jpg"}'::jsonb),
  ('1930425703', '{"src": "/place-photos/1930425703.jpg", "alt": "풀숲 너머 낮은 지붕의 뚜띠콜로리 뮤제오 건물", "credit": "한국관광공사", "license": "KOGL Type 1", "source_url": "https://tong.visitkorea.or.kr/cms/resource/52/4057152_image2_1.jpg"}'::jsonb),
  ('1935482296', '{"src": "/place-photos/1935482296.jpg", "alt": "디어브리즈 간판이 선 건물 1층 매장", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/36/4024236_image2_1.jpg"}'::jsonb),
  ('199553400', '{"src": "/place-photos/199553400.jpg", "alt": "제주삼양동유적에 복원해 둔 초가 움집들", "credit": "한국관광공사", "license": "KOGL Type 1", "source_url": "https://tong.visitkorea.or.kr/cms/resource/22/4096622_image2_1.jpg"}'::jsonb),
  ('2058181539', '{"src": "/place-photos/2058181539.jpg", "alt": "큰 그림 간판이 걸린 선물고팡 공항점 건물", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/22/3502022_image2_1.jpg"}'::jsonb),
  ('2095612103', '{"src": "/place-photos/2095612103.jpg", "alt": "노란 외벽의 선물가게바나나 중문점", "credit": "한국관광공사", "license": "KOGL Type 1", "source_url": "https://tong.visitkorea.or.kr/cms/resource/44/4145344_image2_1.jpg"}'::jsonb),
  ('22304721', '{"src": "/place-photos/22304721.jpg", "alt": "빨간 의자와 화분이 놓인 더아일랜더 가게 앞모습", "credit": "한국관광공사", "license": "KOGL Type 1", "source_url": "https://tong.visitkorea.or.kr/cms/resource/96/4146096_image2_1.jpg"}'::jsonb),
  ('223872321', '{"src": "/place-photos/223872321.jpg", "alt": "초록 간판의 제주소품 함덕점 건물", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/83/4024283_image2_1.jpeg"}'::jsonb),
  ('244366395', '{"src": "/place-photos/244366395.png", "alt": "민트색 문틀의 조랑말을탄돈키호테 가게 앞", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/22/4045022_image2_1.png"}'::jsonb),
  ('247665892', '{"src": "/place-photos/247665892.png", "alt": "산 아래 은색 건물의 종종제주 가게", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/68/4045068_image2_1.png"}'::jsonb),
  ('25118051', '{"src": "/place-photos/25118051.jpg", "alt": "작가 소품이 걸린 바이제주 매장 안", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/98/3579098_image2_1.jpg"}'::jsonb),
  ('25811890', '{"src": "/place-photos/25811890.jpg", "alt": "빨간 벽의 아라리오뮤지엄 탑동시네마 건물", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/17/2931917_image2_1.jpg"}'::jsonb),
  ('25863931', '{"src": "/place-photos/25863931.jpg", "alt": "둥근 건물 1층의 이제주숍 입구", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/21/3396921_image2_1.jpg"}'::jsonb),
  ('306324529', '{"src": "/place-photos/306324529.png", "alt": "귤 그림이 붙은 하얀 오브젝트 제주점 가게 앞", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/21/4045021_image2_1.png"}'::jsonb),
  ('432226197', '{"src": "/place-photos/432226197.jpg", "alt": "LAF 간판이 선 뮤지엄라프 건물과 주차장", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/49/3477649_image2_1.jpg"}'::jsonb),
  ('531445637', '{"src": "/place-photos/531445637.jpg", "alt": "현무암 담 사이 돌하르방미술관 입구", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/99/3077599_image2_1.jpg"}'::jsonb),
  ('662598315', '{"src": "/place-photos/662598315.jpg", "alt": "산방산 아래 놀이기구가 있는 산방산랜드", "credit": "한국관광공사", "license": "KOGL Type 1", "source_url": "https://tong.visitkorea.or.kr/cms/resource/67/4072767_image2_1.jpg"}'::jsonb),
  ('670982182', '{"src": "/place-photos/670982182.jpg", "alt": "귤 그림이 크게 그려진 귤귤스토어 도두점 건물", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/24/4024224_image2_1.jpg"}'::jsonb),
  ('752459708', '{"src": "/place-photos/752459708.jpg", "alt": "나무 판에 세로로 적힌 수풀 간판과 입구", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/86/4024286_image2_1.jpeg"}'::jsonb),
  ('767322313', '{"src": "/place-photos/767322313.jpg", "alt": "하얀 2층 건물의 안녕성산 가게 앞", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/99/4024299_image2_1.jpeg"}'::jsonb),
  ('8045145', '{"src": "/place-photos/8045145.jpg", "alt": "창에 나비 그림이 붙은 이중섭미술관 앞모습", "credit": "한국관광공사", "license": "KOGL Type 1", "source_url": "https://tong.visitkorea.or.kr/cms/resource/93/3533493_image2_1.jpg"}'::jsonb),
  ('8194422', '{"src": "/place-photos/8194422.jpg", "alt": "나무에 둘러싸인 기당미술관 건물과 앞마당 조각", "credit": "Dltjrrb1122", "license": "CC BY-SA 4.0", "source_url": "https://commons.wikimedia.org/wiki/File:%EA%B8%B0%EB%8B%B9%EB%AF%B8%EC%88%A0%EA%B4%80_240727.jpg"}'::jsonb),
  ('8222476', '{"src": "/place-photos/8222476.jpg", "alt": "현무암 돌담에 붙은 김영갑갤러리 두모악 주황색 간판", "credit": "Korea.net / Korean Culture and Information Service", "license": "CC BY-SA 2.0", "source_url": "https://commons.wikimedia.org/wiki/File:KOCIS_Trip_to_Jeju_Island_and_Seoul_(6278663363).jpg"}'::jsonb),
  ('8229205', '{"src": "/place-photos/8229205.jpg", "alt": "밤에 본 포도뮤지엄 건물 앞모습", "credit": "산호숲", "license": "CC BY-SA 4.0", "source_url": "https://commons.wikimedia.org/wiki/File:PODO-Museum-Exterior-2022.jpg"}'::jsonb),
  ('8734404', '{"src": "/place-photos/8734404.jpg", "alt": "갓전시관 간판이 걸린 건물 입구", "credit": "한국관광공사", "license": "KOGL Type 1", "source_url": "https://tong.visitkorea.or.kr/cms/resource_photo/58/4123958_image2_1.jpg"}'::jsonb),
  ('882483584', '{"src": "/place-photos/882483584.jpg", "alt": "돌담 위에 선 제주문학관 건물", "credit": "한국관광공사", "license": "KOGL Type 3", "source_url": "https://tong.visitkorea.or.kr/cms/resource/29/2949529_image2_1.JPG"}'::jsonb),
  ('991620828', '{"src": "/place-photos/991620828.jpg", "alt": "야자수 정원 뒤 아이바가든 유리 건물", "credit": "한국관광공사", "license": "KOGL Type 1", "source_url": "https://tong.visitkorea.or.kr/cms/resource/43/3552843_image2_1.jpg"}'::jsonb)
) as v(id, photo)
where p.id = v.id;
