// 해안 미리 보기 화면의 임시 데이터와 거르기 함수입니다.
// 서버(API)가 생기면 COAST_SPOTS 만 서버 응답으로 바꾸고, 아래 함수는 그대로 씁니다.
import coastSpots from "./coast-spots.json";

/** 명소(해변·절벽·섬)와 포구(항구)를 탭으로 나눠 보여 줍니다. */
export type CoastKind = "명소" | "포구";

export type CoastSpot = {
  id: string;
  kind: CoastKind;
  title: string;
  area: string;
  address: string;
  one_liner: string;
  overview: string;
  enjoy: string[]; // 즐길 거리
  scenery: string[]; // 풍경
  time: string[]; // 가기 좋은 때
  image: string | null; // 사진이 없으면 대체 그림을 보여 줍니다
  image_credit: string | null;
  image_source_url: string | null;
};

export const COAST_SPOTS = coastSpots as CoastSpot[];

export const COAST_KINDS: CoastKind[] = ["명소", "포구"];

/** 위쪽 거르기 판에 칸으로 보여 줄 묶음. key 는 CoastSpot 의 필드 이름입니다. */
export type FilterKey = "area" | "enjoy" | "scenery" | "time";
export type CoastFilters = Partial<Record<FilterKey, string>>;

export const FILTER_GROUPS: { key: FilterKey; label: string; options: string[] }[] = [
  { key: "area", label: "지역", options: ["제주시", "동부", "서부", "서귀포"] },
  { key: "enjoy", label: "즐길 거리", options: ["일출", "일몰", "해수욕", "산책", "배 타기", "해산물", "카페", "사진"] },
  { key: "scenery", label: "풍경", options: ["모래 해변", "기암절벽", "오름", "섬", "등대", "항구"] },
  { key: "time", label: "가기 좋은 때", options: ["아침", "낮", "해 질 녘", "밤"] },
];

export type CoastSort = "추천순" | "가나다순";
export const COAST_SORTS: CoastSort[] = ["추천순", "가나다순"];

/** 한 관광지가 거르기 조건 하나(key=value)에 맞는지. area 는 글자 하나, 나머지는 목록입니다. */
function matches(spot: CoastSpot, key: FilterKey, value: string): boolean {
  const field = spot[key];
  return Array.isArray(field) ? field.includes(value) : field === value;
}

/**
 * 탭(kind) · 검색어(q) · 거르기 조건(filters)에 모두 맞는 곳만 골라 정렬해 돌려줍니다.
 * 빈 조건은 무시합니다. 원래 배열은 바꾸지 않습니다.
 */
export function browseCoast(
  spots: CoastSpot[],
  { kind, q = "", filters = {}, sort = "추천순" }: { kind: CoastKind; q?: string; filters?: CoastFilters; sort?: CoastSort },
): CoastSpot[] {
  const word = q.trim().toLowerCase();
  const picked = spots.filter((spot) => {
    if (spot.kind !== kind) return false;
    if (word) {
      // 이름·한 줄 소개·주소·태그 어디에든 들어 있으면 보여 줍니다
      const text = [spot.title, spot.one_liner, spot.address, ...spot.enjoy, ...spot.scenery].join(" ").toLowerCase();
      if (!text.includes(word)) return false;
    }
    return (Object.entries(filters) as [FilterKey, string | undefined][]).every(
      ([key, value]) => !value || matches(spot, key, value),
    );
  });
  // 추천순은 데이터 파일에 적힌 순서(사람이 고른 순서) 그대로입니다
  return sort === "가나다순" ? [...picked].sort((a, b) => a.title.localeCompare(b.title, "ko")) : picked;
}

/** 같은 조건을 한 번 더 누르면 풀리고, 다른 값을 누르면 바뀝니다. (한 칸에 하나만 고름) */
export function toggleFilter(filters: CoastFilters, key: FilterKey, value: string): CoastFilters {
  const next = { ...filters };
  if (next[key] === value) delete next[key];
  else next[key] = value;
  return next;
}

/** 탭마다 몇 곳이 있는지 (탭 옆 숫자) */
export function countByKind(spots: CoastSpot[]): Record<CoastKind, number> {
  return {
    명소: spots.filter((spot) => spot.kind === "명소").length,
    포구: spots.filter((spot) => spot.kind === "포구").length,
  };
}

/** 미리 보기 아래 "비슷한 곳": 같은 탭에서 풍경이 하나라도 겹치는 곳을 최대 limit 개 */
export function similarSpots(spots: CoastSpot[], target: CoastSpot, limit = 3): CoastSpot[] {
  return spots
    .filter((spot) => spot.id !== target.id && spot.kind === target.kind)
    .filter((spot) => spot.scenery.some((s) => target.scenery.includes(s)))
    .slice(0, limit);
}
