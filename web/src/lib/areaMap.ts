// 첫 화면 "제주 지역 지도"(개략도)의 그림 자료와 순수 계산. 화면 없이 areaMap.test.ts 에서 시험합니다.
// 가게 주소를 좌표로 바꾸지 않고, 가게의 지역(읍·면)마다 개수를 세어 그 지역 자리에 동그라미로 보여 줍니다.
// 해안선과 지역 자리는 대략의 위도·경도로 그린 것이라 실제 경계·거리와 다릅니다(화면에 "개략도"라고 밝힘).

/** 지도 그림의 크기 (SVG viewBox). 위도·경도 → 이 칸으로 바꿉니다. */
export const MAP_WIDTH = 880;
export const MAP_HEIGHT = 520;

// 경도 1도와 위도 1도의 실제 길이 비율(북위 33도에서 약 1 : 1.19)을 맞춰 섬이 납작해지지 않게 합니다.
const LNG0 = 126.12;
const LAT0 = 33.6;
const X_PER_LNG = 1000;
const Y_PER_LAT = 1190;

/** 위도 · 경도 → 지도 그림의 x · y */
export function toMap(lat: number, lng: number): { x: number; y: number } {
  return { x: (lng - LNG0) * X_PER_LNG, y: (LAT0 - lat) * Y_PER_LAT };
}

// 제주도 해안선을 대략 따라가는 점들 (서쪽 끝 → 북쪽 해안 → 동쪽 → 남쪽 해안)
const COAST: [number, number][] = [
  [33.3, 126.16], [33.36, 126.2], [33.4, 126.24], [33.43, 126.27], [33.46, 126.31], [33.48, 126.37],
  [33.5, 126.44], [33.515, 126.5], [33.52, 126.55], [33.53, 126.61], [33.545, 126.67], [33.56, 126.74],
  [33.555, 126.8], [33.53, 126.86], [33.505, 126.91], [33.475, 126.935], [33.45, 126.94], [33.42, 126.92],
  [33.38, 126.88], [33.33, 126.85], [33.3, 126.8], [33.27, 126.73], [33.26, 126.66], [33.245, 126.58],
  [33.24, 126.5], [33.235, 126.43], [33.225, 126.37], [33.215, 126.3], [33.205, 126.26], [33.22, 126.22],
  [33.255, 126.18],
];

/** 섬 테두리 SVG path */
export const ISLAND_PATH =
  COAST.map(([lat, lng], i) => {
    const { x, y } = toMap(lat, lng);
    return `${i === 0 ? "M" : "L"}${x.toFixed(1)},${y.toFixed(1)}`;
  }).join(" ") + " Z";

/** 우도 (작은 섬) */
// 지역 버튼(AREA_SPOTS 의 우도)과 같은 자리에 둬서 동그라미가 섬 위에 얹히게 합니다. 버튼 뒤로 테두리가 보이도록 조금 크게 그립니다.
export const UDO = { ...toMap(33.52, 126.955), rx: 38, ry: 30 };

/** 한라산 자리 (가운데 표시용) */
export const HALLASAN = toMap(33.362, 126.533);

/**
 * 지역 → 지도에 놓을 자리와 짧은 이름. 자리는 그 읍·면 중심 근처의 대략 위치이고,
 * 좁은 화면에서 이름표가 겹치지 않도록 몇 곳은 조금 옮겼습니다. (서버 area 값과 글자가 같아야 함)
 */
export const AREA_SPOTS: { area: string; short: string; lat: number; lng: number }[] = [
  { area: "제주시 시내", short: "제주시내", lat: 33.49, lng: 126.52 },
  { area: "제주시 애월읍", short: "애월", lat: 33.47, lng: 126.36 },
  { area: "제주시 한림읍", short: "한림", lat: 33.4, lng: 126.26 },
  { area: "제주시 한경면", short: "한경", lat: 33.32, lng: 126.2 },
  { area: "제주시 조천읍", short: "조천", lat: 33.5, lng: 126.67 },
  { area: "제주시 구좌읍", short: "구좌", lat: 33.51, lng: 126.79 },
  { area: "제주시 우도면", short: "우도", lat: 33.52, lng: 126.955 },
  { area: "서귀포시 시내", short: "서귀포시내", lat: 33.27, lng: 126.52 },
  { area: "서귀포시 대정읍", short: "대정", lat: 33.235, lng: 126.27 },
  { area: "서귀포시 안덕면", short: "안덕", lat: 33.285, lng: 126.355 },
  { area: "서귀포시 남원읍", short: "남원", lat: 33.295, lng: 126.68 },
  { area: "서귀포시 표선면", short: "표선", lat: 33.345, lng: 126.8 },
  { area: "서귀포시 성산읍", short: "성산", lat: 33.415, lng: 126.89 },
];

/** 지도 그림 안의 자리 → 지도 칸의 왼쪽 · 위 비율(%). 이름표(HTML)를 그림 위에 얹을 때 씁니다. */
export function spotPercent(lat: number, lng: number): { left: number; top: number } {
  const { x, y } = toMap(lat, lng);
  return { left: (x / MAP_WIDTH) * 100, top: (y / MAP_HEIGHT) * 100 };
}

/** 가게 수 → 동그라미 지름(px). 넓이가 개수에 비례하도록 제곱근을 씁니다. 0곳은 가장 작게. */
export function bubbleSize(count: number, max: number, min = 14, biggest = 46): number {
  if (count <= 0 || max <= 0) return min;
  return Math.round(min + (biggest - min) * Math.sqrt(count / max));
}
