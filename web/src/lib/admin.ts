// 관리자 화면(/admin)의 순수 함수: 입력칸 ↔ 서버로 보낼 모양, 저장 전 검사. 화면 없이 테스트합니다.
// 관리자가 고치는 것은 가게의 이름 · 종류 · 지역 · 주소 · 좌표 · 분위기 요약뿐입니다(docs/api.md 의 /admin/places).
import type { Place, PlaceCategory, PlaceDetails } from "./places";

/** 관리자 가게 목록의 쿼리 글자. 관리자 목록은 번호 쪽 넘기기라 page 를 씁니다(공개 목록만 커서). size 는 20 */
export function adminPlacesQuery(filter: { category: string; q: string }, page: number): string {
  const params = new URLSearchParams();
  if (filter.category && filter.category !== "전체") params.set("category", filter.category);
  const q = filter.q.trim();
  if (q) params.set("q", q);
  params.set("page", String(Math.max(1, Math.trunc(page))));
  params.set("size", "20");
  return `?${params.toString()}`;
}

/** 제주도와 딸린 섬이 들어가는 넉넉한 사각형. 서버의 services/admin_places.py 와 같은 값입니다. */
export const JEJU_BOUNDS = { lat: [33.0, 34.0], lng: [126.0, 127.0] } as const;

/** 입력칸은 모두 글자로 다룹니다 (좌표도 글자로 받아 보낼 때 숫자로 바꿈) */
export type PlaceForm = {
  name: string;
  category: PlaceCategory;
  area: string;
  address: string;
  kakao_url: string;
  lat: string;
  lng: string;
  one_liner: string;
  atmosphere: string;
  stay: string;
  tip: string;
  note: string;
};

/** PUT · POST /admin/places 로 보내는 몸 (id · photo 는 보내지 않음) */
export type PlacePayload = {
  name: string;
  category: PlaceCategory;
  area: string;
  kakao_category: string;
  address: string;
  kakao_url: string;
  lat: number | null;
  lng: number | null;
  details: PlaceDetails | null;
};

export const EMPTY_FORM: PlaceForm = {
  name: "",
  category: "소품샵",
  area: "제주시 시내",
  address: "",
  kakao_url: "",
  lat: "",
  lng: "",
  one_liner: "",
  atmosphere: "",
  stay: "",
  tip: "",
  note: "",
};

/** 고칠 가게의 현재 값을 입력칸으로 */
export function formFromPlace(place: Place): PlaceForm {
  const d = place.details;
  return {
    name: place.name,
    category: place.category,
    area: place.area,
    address: place.address,
    kakao_url: place.kakao_url,
    lat: place.lat == null ? "" : String(place.lat),
    lng: place.lng == null ? "" : String(place.lng),
    one_liner: d?.one_liner ?? "",
    atmosphere: d?.atmosphere ?? "",
    stay: d?.stay ?? "",
    tip: d?.tip ?? "",
    note: d?.note ?? "",
  };
}

function toNumber(text: string): number | null {
  const t = text.trim();
  return t === "" ? null : Number(t);
}

/** 저장 전 검사. 문제가 있으면 화면에 보여 줄 문구, 없으면 "" */
export function validateForm(form: PlaceForm): string {
  if (!form.name.trim()) return "가게 이름을 입력해 주세요.";
  const lat = toNumber(form.lat);
  const lng = toNumber(form.lng);
  if ((lat === null) !== (lng === null)) return "위도와 경도는 둘 다 입력하거나 둘 다 비워 주세요.";
  if (lat !== null && !Number.isFinite(lat)) return "위도는 숫자로 넣어 주세요.";
  if (lng !== null && !Number.isFinite(lng)) return "경도는 숫자로 넣어 주세요.";
  if (lat !== null && lng !== null) {
    const [latMin, latMax] = JEJU_BOUNDS.lat;
    const [lngMin, lngMax] = JEJU_BOUNDS.lng;
    if (lat < latMin || lat > latMax || lng < lngMin || lng > lngMax) {
      return `좌표가 제주 밖이에요. 위도 ${latMin}~${latMax}, 경도 ${lngMin}~${lngMax} 안의 값을 넣어 주세요.`;
    }
  }
  const url = form.kakao_url.trim();
  // 서버(services/admin_places.py)와 같은 규칙: https 만. 화면에서 먼저 알려 주어 저장 실패를 줄입니다.
  if (url && !/^https:\/\//i.test(url)) return "카카오맵 주소는 https:// 로 시작해야 해요.";
  return "";
}

/**
 * 입력칸 → 서버로 보낼 몸. original 이 있으면(고치기) 화면에 없는 값(카카오 업종 · 파는 것 · 출처 · 확인한 날)은 그대로 이어 갑니다.
 * 분위기 요약 칸이 모두 비었고 원래 요약도 없으면 details 는 null 입니다.
 */
export function payloadFromForm(form: PlaceForm, original?: Place): PlacePayload {
  const old = original?.details ?? null;
  const texts = [form.one_liner, form.atmosphere, form.stay, form.tip, form.note].map((t) => t.trim());
  const hasText = texts.some(Boolean);
  const details: PlaceDetails | null =
    hasText || old
      ? {
          items: old?.items ?? [],
          sources: old?.sources ?? [],
          checked_at: old?.checked_at ?? "",
          one_liner: texts[0],
          atmosphere: texts[1],
          stay: texts[2],
          tip: texts[3],
          note: texts[4],
        }
      : null;
  return {
    name: form.name.trim(),
    category: form.category,
    area: form.area,
    kakao_category: original?.kakao_category ?? "",
    address: form.address.trim(),
    kakao_url: form.kakao_url.trim(),
    lat: toNumber(form.lat),
    lng: toNumber(form.lng),
    details,
  };
}

/** GET /admin/places 의 응답 (관리자 목록은 번호 쪽 넘기기라 page 가 있고, 가게마다 hidden 이 있음) */
export type AdminPlacePage = { items: Place[]; total: number; page: number; size: number };

/** GET /admin/users 의 사용자 한 명 (정지 여부 · 사유 포함) */
export type AdminUser = {
  id: string;
  email: string | null;
  created_at: string | null;
  last_sign_in_at: string | null;
  suspended: boolean;
  suspended_at: string | null;
  reason: string;
};

export type AdminUserPage = { items: AdminUser[]; total: number; page: number; size: number };

/** "2026-12-07T00:35:44+00:00" → "2026-12-07" (목록에 날짜만 보여 줄 때). 없으면 "-" */
export function shortDate(iso: string | null): string {
  return iso ? iso.slice(0, 10) : "-";
}
