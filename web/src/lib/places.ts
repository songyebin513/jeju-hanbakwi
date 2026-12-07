// 실제 가게 목록 화면(/places)의 자료 모양과 순수 함수입니다.
// 가게는 카카오맵에서 모은 실제 장소 549곳이고, 서버(GET /places)가 거르고 쪽을 나눠 줍니다(docs/api.md).

/** 자유 이용 라이선스를 확인한 공개 사진 (docs/photo-credits.md) */
export type PlacePhoto = {
  src: string; // web/public 아래 경로, 예: /place-photos/8229205.jpg
  alt: string;
  credit: string; // 찍은 사람
  license: string; // CC BY-SA 4.0 등
  source_url: string; // 원본 페이지
};

export type PlaceCategory = "소품샵" | "기념품샵" | "공방" | "전시";

export type Place = {
  id: string; // 카카오맵 장소 번호
  name: string;
  category: PlaceCategory;
  area: string; // 읍·면 단위 (예: 제주시 애월읍, 제주시 시내)
  kakao_category: string; // 카카오맵 업종 그대로 (예: 인테리어장식판매)
  address: string;
  kakao_url: string;
  /** 자유 이용 라이선스를 확인한 공개 사진(위키미디어 공용 등). 대부분 null 이고, 그때는 종류별 그림 판을 그립니다. */
  photo?: PlacePhoto | null;
  /** 웹 자료를 직접 읽고 요약한 분위기 · 파는 것 · 가격 (출처 포함). 자료가 없는 곳은 null. */
  details?: PlaceDetails | null;
  /** 브이월드(국토교통부) 지오코더로 주소를 바꾼 건물 위치. 없으면 null. */
  lat?: number | null;
  lng?: number | null;
  /** 근처 찾기 · 챗봇 기준점에서의 직선 거리(km, 소수 첫째 자리). 그 밖의 목록에는 없습니다. */
  distance_km?: number | null;
  /** 관리자 목록에서만 옵니다. 숨긴 가게면 true (공개 주소에는 숨긴 가게가 아예 나오지 않음). */
  hidden?: boolean;
};

/** GET /places/nearby 의 응답 (total: 반경 안 전체 수) */
export type NearbyList = { items: Place[]; total: number };

/** 시트의 "이 근처 다른 가게": 이 반경 안에서 가까운 순으로 이만큼 */
export const NEARBY_RADIUS_KM = 5;
export const NEARBY_LIMIT = 5;

/** 가게 기준 근처 찾기 쿼리. 좌표가 없는 가게면 "" (찾지 않음) */
export function nearbyQuery(place: Place, radiusKm = NEARBY_RADIUS_KM, limit = NEARBY_LIMIT): string {
  if (place.lat == null || place.lng == null) return "";
  const params = new URLSearchParams({
    lat: String(place.lat),
    lng: String(place.lng),
    exclude: place.id,
    radius_km: String(radiusKm),
    limit: String(limit),
  });
  return `?${params.toString()}`;
}

/** 0.2 → "200m", 1.25 → "1.3km" (서버가 소수 첫째 자리로 줍니다) */
export function formatDistance(km: number): string {
  return km < 1 ? `${Math.round(km * 1000)}m` : `${km.toFixed(1)}km`;
}

export type PlaceDetails = {
  one_liner: string;
  atmosphere: string;
  items: { name: string; price: string }[]; // 가격은 출처에 나온 경우에만
  stay: string;
  tip: string;
  note: string; // 출처가 오래됐거나 확인 못 한 점
  checked_at: string; // 자료를 모은 날 (YYYY-MM-DD)
  sources: { title: string; url: string; date: string }[];
};

/** "2026-12-01" → "2026년 12월 1일" (요약을 언제 모았는지 화면에 보여 줄 때) */
export function koreanDate(iso: string): string {
  const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(iso);
  return match ? `${match[1]}년 ${Number(match[2])}월 ${Number(match[3])}일` : iso;
}

/** GET /places 의 응답 */
/** next_cursor 가 null 이면 마지막입니다. 값이 있으면 그대로 cursor 로 보내 이어 받습니다(뜻을 풀지 않음). */
export type PlacePage = { items: Place[]; total: number; next_cursor: string | null; size: number };

/** 종류 칩. "전체" 는 거르지 않음입니다. */
export const PLACE_CATEGORIES: ("전체" | PlaceCategory)[] = ["전체", "소품샵", "기념품샵", "공방", "전시"];

/** 지역 칩. 서버의 area 값과 글자가 똑같아야 합니다(docs/api.md). "전체 지역" 은 거르지 않음입니다. */
export const PLACE_AREAS = [
  "전체 지역",
  "제주시 시내",
  "제주시 애월읍",
  "제주시 한림읍",
  "제주시 한경면",
  "제주시 조천읍",
  "제주시 구좌읍",
  "제주시 우도면",
  "서귀포시 시내",
  "서귀포시 대정읍",
  "서귀포시 안덕면",
  "서귀포시 남원읍",
  "서귀포시 표선면",
  "서귀포시 성산읍",
];

/** 한 번에 받아 오는 개수. "더 보기" 를 누를 때마다 이만큼 더 받습니다. */
export const PLACE_PAGE_SIZE = 30;
/** 서버가 받는 size 의 상한(docs/api.md). 이보다 크게 보내면 서버가 422 로 거절합니다. */
export const PLACE_MAX_PAGE_SIZE = 50;

export type PlaceFilter = { category: string; area: string; q: string };

/**
 * 고른 조건으로 GET /places 의 쿼리 글자를 만듭니다. "전체" · 빈 검색어는 보내지 않습니다.
 * cursor: 처음 요청은 null(보내지 않음), 이어 받을 때는 앞 응답의 next_cursor 를 그대로. size 는 1~50 으로 맞춥니다.
 */
export function placesQuery(filter: PlaceFilter, cursor: string | null, size = PLACE_PAGE_SIZE): string {
  const params = new URLSearchParams();
  if (filter.category && filter.category !== "전체") params.set("category", filter.category);
  if (filter.area && filter.area !== "전체 지역") params.set("area", filter.area);
  const q = filter.q.trim();
  if (q) params.set("q", q);
  if (cursor) params.set("cursor", cursor);
  params.set("size", String(Math.min(Math.max(Math.trunc(size), 1), PLACE_MAX_PAGE_SIZE)));
  return `?${params.toString()}`;
}

/** "더 보기" 로 받은 쪽을 이어 붙입니다. 그 사이 목록이 바뀌어 같은 가게가 또 오면 한 번만 둡니다. */
export function appendPlaces(prev: Place[], next: Place[]): Place[] {
  const seen = new Set(prev.map((place) => place.id));
  return [...prev, ...next.filter((place) => !seen.has(place.id))];
}

/** 아직 받아 오지 않은 가게가 남았는지: 서버가 next_cursor 를 줬을 때만입니다(null 이면 "더 보기" 를 숨깁니다). */
export function hasMorePlaces(nextCursor: string | null | undefined): boolean {
  return Boolean(nextCursor);
}

/** "제주특별자치도 " 는 모든 주소에 붙어 있어 화면에서는 뺍니다. */
export function shortAddress(address: string): string {
  return address.replace(/^제주특별자치도\s*/, "");
}

/** 머리띠 메뉴의 ?type= 값 → 종류 칩 값. 모르는 값이면 null (아무것도 바꾸지 않음). brand.ts 의 NAV_TEXT 와 짝 */
const TYPE_PARAM: Record<string, PlaceCategory> = { shop: "소품샵", souvenir: "기념품샵", craft: "공방", exhibition: "전시" };
export function categoryFromParam(type: string | null | undefined): PlaceCategory | null {
  return (type && TYPE_PARAM[type.toLowerCase()]) || null;
}

/**
 * CURATED PICKS: 받아 온 가게 중 분위기 요약(details.one_liner)이 있는 곳만, 사진이 있는 곳을 먼저, 그다음 이름 순으로 count 곳.
 * 지어낸 가게 없이 서버가 준 목록 안에서만 고릅니다.
 */
export function pickCurated(items: Place[], count: number): Place[] {
  return items
    .filter((place) => Boolean(place.details?.one_liner))
    .sort((a, b) => Number(Boolean(b.photo)) - Number(Boolean(a.photo)) || a.name.localeCompare(b.name, "ko"))
    .slice(0, count);
}
