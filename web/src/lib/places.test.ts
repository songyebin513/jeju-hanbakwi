import { describe, expect, it } from "vitest";
import { appendPlaces, formatDistance, hasMorePlaces, koreanDate, nearbyQuery, PLACE_AREAS, placesQuery, shortAddress, type Place } from "./places";

describe("koreanDate", () => {
  it("YYYY-MM-DD 를 한국어 날짜로 바꾸고, 모양이 다르면 그대로 둔다", () => {
    expect(koreanDate("2026-12-01")).toBe("2026년 12월 1일");
    expect(koreanDate("2026-12")).toBe("2026-12");
  });
});

const place = (id: string): Place => ({
  id,
  name: `가게 ${id}`,
  category: "소품샵",
  area: "제주시 애월읍",
  kakao_category: "인테리어장식판매",
  address: "제주특별자치도 제주시 애월읍 어딘가 1",
  kakao_url: `https://place.map.kakao.com/${id}`,
});

describe("placesQuery", () => {
  it("'전체' 와 빈 검색어는 보내지 않고 쪽만 보낸다", () => {
    expect(placesQuery({ category: "전체", area: "전체 지역", q: "  " }, 1)).toBe("?page=1&size=30");
  });

  it("고른 종류 · 지역 · 검색어(앞뒤 공백 뺌)를 한글 그대로 안전하게 담는다", () => {
    const query = new URLSearchParams(placesQuery({ category: "공방", area: "제주시 애월읍", q: " 귤 " }, 3, 10));
    expect(Object.fromEntries(query)).toEqual({ category: "공방", area: "제주시 애월읍", q: "귤", page: "3", size: "10" });
  });

  it("검색어의 & · = 같은 글자가 다른 조건으로 새지 않는다", () => {
    const query = new URLSearchParams(placesQuery({ category: "전체", area: "전체 지역", q: "a&area=x" }, 1));
    expect(query.get("q")).toBe("a&area=x");
    expect(query.get("area")).toBeNull();
  });
});

describe("appendPlaces", () => {
  it("다음 쪽을 이어 붙이되 이미 있는 가게는 다시 넣지 않는다", () => {
    expect(appendPlaces([place("1"), place("2")], [place("2"), place("3")]).map((p) => p.id)).toEqual(["1", "2", "3"]);
  });
});

describe("hasMorePlaces", () => {
  it("받아 온 수가 전체보다 적을 때만 더 있다", () => {
    expect(hasMorePlaces(30, 549)).toBe(true);
    expect(hasMorePlaces(549, 549)).toBe(false);
    expect(hasMorePlaces(0, 0)).toBe(false);
  });
});

describe("shortAddress", () => {
  it("모든 주소에 붙은 '제주특별자치도' 를 뺀다", () => {
    expect(shortAddress("제주특별자치도 서귀포시 이중섭로 26-1")).toBe("서귀포시 이중섭로 26-1");
    expect(shortAddress("서귀포시 이중섭로 26-1")).toBe("서귀포시 이중섭로 26-1");
  });
});

describe("PLACE_AREAS", () => {
  it("'전체 지역' 하나와 서버의 읍·면 지역 13곳", () => {
    expect(PLACE_AREAS[0]).toBe("전체 지역");
    expect(PLACE_AREAS).toHaveLength(14);
    expect(new Set(PLACE_AREAS).size).toBe(14);
  });
});

describe("근처 가게 (formatDistance · nearbyQuery)", () => {
  const base = { id: "101", name: "귤빛소품", category: "소품샵", area: "제주시 애월읍", kakao_category: "", address: "", kakao_url: "" } as const;

  it("1km 아래는 m, 그 위는 km 로 보여 준다", () => {
    expect(formatDistance(0.2)).toBe("200m");
    expect(formatDistance(0)).toBe("0m");
    expect(formatDistance(1)).toBe("1.0km");
    expect(formatDistance(12.34)).toBe("12.3km");
  });

  it("좌표 · 자기 자신 제외 · 반경 · 개수를 쿼리로 만든다", () => {
    const query = new URLSearchParams(nearbyQuery({ ...base, lat: 33.46, lng: 126.31 }).slice(1));
    expect(Object.fromEntries(query)).toEqual({ lat: "33.46", lng: "126.31", exclude: "101", radius_km: "5", limit: "5" });
  });

  it("좌표가 없는 가게는 빈 글 (찾지 않음)", () => {
    expect(nearbyQuery(base)).toBe("");
    expect(nearbyQuery({ ...base, lat: null, lng: null })).toBe("");
  });
});
