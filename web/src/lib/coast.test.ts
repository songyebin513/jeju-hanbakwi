import { describe, expect, it } from "vitest";
import { browseCoast, COAST_SPOTS, countByKind, FILTER_GROUPS, similarSpots, toggleFilter, type CoastSpot } from "./coast";

function spot(partial: Partial<CoastSpot>): CoastSpot {
  return {
    id: "X", kind: "명소", title: "이름", area: "동부", address: "", one_liner: "", overview: "",
    enjoy: [], scenery: [], time: [], image: null, image_credit: null, image_source_url: null,
    ...partial,
  };
}

const SPOTS = [
  spot({ id: "1", title: "하늘해변", area: "동부", enjoy: ["일출"], scenery: ["모래 해변"] }),
  spot({ id: "2", title: "가람절벽", area: "서부", enjoy: ["일몰", "산책"], scenery: ["기암절벽"] }),
  spot({ id: "3", title: "나루항", kind: "포구", area: "서부", enjoy: ["배 타기"], scenery: ["항구"] }),
  spot({ id: "4", title: "다솜해변", area: "서부", enjoy: ["일몰"], scenery: ["모래 해변"] }),
];

describe("browseCoast", () => {
  it("탭(kind)에 맞는 곳만 돌려준다", () => {
    expect(browseCoast(SPOTS, { kind: "포구" }).map((s) => s.id)).toEqual(["3"]);
  });

  it("검색어는 이름과 태그에서 찾는다", () => {
    expect(browseCoast(SPOTS, { kind: "명소", q: "절벽" }).map((s) => s.id)).toEqual(["2"]);
    expect(browseCoast(SPOTS, { kind: "명소", q: "  일몰 " }).map((s) => s.id)).toEqual(["2", "4"]);
  });

  it("거르기 조건은 모두 맞아야 한다 (지역은 글자, 나머지는 목록)", () => {
    const result = browseCoast(SPOTS, { kind: "명소", filters: { area: "서부", scenery: "모래 해변" } });
    expect(result.map((s) => s.id)).toEqual(["4"]);
  });

  it("빈 조건은 무시한다", () => {
    expect(browseCoast(SPOTS, { kind: "명소", filters: { area: undefined } })).toHaveLength(3);
  });

  it("가나다순으로 정렬하되 원래 배열은 바꾸지 않는다", () => {
    const result = browseCoast(SPOTS, { kind: "명소", sort: "가나다순" });
    expect(result.map((s) => s.title)).toEqual(["가람절벽", "다솜해변", "하늘해변"]);
    expect(SPOTS[0].id).toBe("1");
  });
});

describe("toggleFilter", () => {
  it("같은 값을 다시 누르면 풀리고, 다른 값은 바뀐다", () => {
    const once = toggleFilter({}, "area", "동부");
    expect(once).toEqual({ area: "동부" });
    expect(toggleFilter(once, "area", "서부")).toEqual({ area: "서부" });
    expect(toggleFilter(once, "area", "동부")).toEqual({});
  });
});

describe("countByKind · similarSpots", () => {
  it("탭마다 개수를 센다", () => {
    expect(countByKind(SPOTS)).toEqual({ 명소: 3, 포구: 1 });
  });

  it("같은 탭에서 풍경이 겹치는 곳을 고르고 자기 자신은 뺀다", () => {
    expect(similarSpots(SPOTS, SPOTS[0]).map((s) => s.id)).toEqual(["4"]);
  });
});

describe("임시 데이터 (coast-spots.json)", () => {
  it("id 가 겹치지 않는다", () => {
    const ids = COAST_SPOTS.map((s) => s.id);
    expect(new Set(ids).size).toBe(ids.length);
  });

  it("모든 태그가 거르기 판에 있는 값이다 (오타 방지)", () => {
    for (const group of FILTER_GROUPS) {
      for (const s of COAST_SPOTS) {
        const values = Array.isArray(s[group.key]) ? (s[group.key] as string[]) : [s[group.key] as string];
        for (const value of values) expect(group.options, `${s.title} 의 ${value}`).toContain(value);
      }
    }
  });

  it("사진이 있으면 출처도 있다", () => {
    for (const s of COAST_SPOTS.filter((s) => s.image)) {
      expect(s.image_credit, s.title).toBeTruthy();
      expect(s.image_source_url, s.title).toBeTruthy();
    }
  });
});
