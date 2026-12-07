import { describe, expect, it } from "vitest";
import { appendPlaces, categoryFromParam, formatDistance, hasMorePlaces, koreanDate, nearbyQuery, PLACE_AREAS, PLACE_MAX_PAGE_SIZE, pickCurated, placesQuery, shortAddress, type Place } from "./places";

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
  it("'전체' 와 빈 검색어는 보내지 않고, 처음 요청에는 cursor 도 보내지 않는다", () => {
    expect(placesQuery({ category: "전체", area: "전체 지역", q: "  " }, null)).toBe("?size=30");
  });

  it("고른 종류 · 지역 · 검색어(앞뒤 공백 뺌)와 cursor 를 한글 그대로 안전하게 담는다", () => {
    const query = new URLSearchParams(placesQuery({ category: "공방", area: "제주시 애월읍", q: " 귤 " }, "abc_-", 10));
    expect(Object.fromEntries(query)).toEqual({ category: "공방", area: "제주시 애월읍", q: "귤", cursor: "abc_-", size: "10" });
  });

  it("검색어의 & · = 같은 글자가 다른 조건으로 새지 않는다", () => {
    const query = new URLSearchParams(placesQuery({ category: "전체", area: "전체 지역", q: "a&area=x" }, null));
    expect(query.get("q")).toBe("a&area=x");
    expect(query.get("area")).toBeNull();
  });

  it("size 는 서버 상한 1~50 안으로 맞춰 보낸다", () => {
    const size = (n: number) => new URLSearchParams(placesQuery({ category: "전체", area: "전체 지역", q: "" }, null, n)).get("size");
    expect(size(500)).toBe("50");
    expect(size(0)).toBe("1");
    expect(size(-3)).toBe("1");
    expect(size(30)).toBe("30");
    expect(PLACE_MAX_PAGE_SIZE).toBe(50);
  });
});

describe("appendPlaces", () => {
  it("다음 쪽을 이어 붙이되 이미 있는 가게는 다시 넣지 않는다", () => {
    expect(appendPlaces([place("1"), place("2")], [place("2"), place("3")]).map((p) => p.id)).toEqual(["1", "2", "3"]);
  });
});

describe("hasMorePlaces", () => {
  it("서버가 next_cursor 를 줬을 때만 더 있다 (null 이면 더 보기를 숨김)", () => {
    expect(hasMorePlaces("eyJ4IjoxfQ")).toBe(true);
    expect(hasMorePlaces(null)).toBe(false);
    expect(hasMorePlaces(undefined)).toBe(false);
    expect(hasMorePlaces("")).toBe(false);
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

describe("categoryFromParam (머리띠 메뉴 → 종류)", () => {
  it("영문 메뉴 값을 종류로 바꾸고, 모르는 값은 null", () => {
    expect(categoryFromParam("shop")).toBe("소품샵");
    expect(categoryFromParam("CRAFT")).toBe("공방");
    expect(categoryFromParam("exhibition")).toBe("전시");
    expect(categoryFromParam("souvenir")).toBe("기념품샵");
    expect(categoryFromParam("hotel")).toBeNull();
    expect(categoryFromParam(null)).toBeNull();
  });
});

describe("pickCurated", () => {
  const base = { category: "소품샵", area: "제주시 시내", kakao_category: "", address: "", kakao_url: "" } as const;
  const details = { one_liner: "한 줄", atmosphere: "", items: [], stay: "", tip: "", note: "", checked_at: "2026-12-01", sources: [] };
  const photo = { src: "/p.jpg", alt: "", credit: "", license: "", source_url: "" };
  const list: Place[] = [
    { ...base, id: "1", name: "다", details },
    { ...base, id: "2", name: "가" }, // 요약 없음 → 빠짐
    { ...base, id: "3", name: "나", details },
    { ...base, id: "4", name: "라", details, photo },
  ];
  it("요약 있는 곳만, 사진 있는 곳 먼저, 그다음 이름 순", () => {
    expect(pickCurated(list, 3).map((p) => p.id)).toEqual(["4", "3", "1"]);
  });
  it("개수를 넘지 않고, 원래 배열을 바꾸지 않는다", () => {
    expect(pickCurated(list, 1)).toHaveLength(1);
    expect(list.map((p) => p.id)).toEqual(["1", "2", "3", "4"]);
  });
});
