import { describe, expect, it } from "vitest";
import { countByCategory, findShops, SHOP_AREAS, SHOP_CATEGORIES, SHOP_MOODS, SHOPS, toggleMood, type Shop } from "./shops";

function shop(partial: Partial<Shop>): Shop {
  return {
    id: "x", name: "가게", category: "소품샵", area: "제주시", mood: "바다", one_liner: "", atmosphere: "",
    keywords: [], items: [], stay: "", tip: "",
    ...partial,
  };
}

const LIST = [
  shop({ id: "a", name: "파랑집", category: "소품샵", area: "제주시", mood: "바다", items: [{ name: "유리 캔들", price: "" }] }),
  shop({ id: "b", name: "노랑집", category: "기념품샵", area: "애월·한림", mood: "귤빛", keywords: ["아늑함"] }),
  shop({ id: "c", name: "돌집", category: "공방", area: "제주시", mood: "현무암" }),
];

describe("findShops", () => {
  it("조건이 없거나 '전체' 면 모두 돌려준다", () => {
    expect(findShops(LIST)).toHaveLength(3);
    expect(findShops(LIST, { category: "전체", area: "전체 지역", moods: [] })).toHaveLength(3);
  });

  it("종류와 지역을 함께 거른다", () => {
    expect(findShops(LIST, { category: "공방", area: "제주시" }).map((s) => s.id)).toEqual(["c"]);
    expect(findShops(LIST, { category: "공방", area: "애월·한림" })).toEqual([]);
  });

  it("분위기는 여러 개 중 하나라도 맞으면 된다", () => {
    expect(findShops(LIST, { moods: ["바다", "현무암"] }).map((s) => s.id)).toEqual(["a", "c"]);
  });

  it("검색어는 파는 물건과 분위기 낱말에서도 찾는다", () => {
    expect(findShops(LIST, { q: "캔들" }).map((s) => s.id)).toEqual(["a"]);
    expect(findShops(LIST, { q: " 아늑 " }).map((s) => s.id)).toEqual(["b"]);
  });
});

describe("toggleMood · countByCategory", () => {
  it("분위기를 켜고 끄며 원래 배열은 바꾸지 않는다", () => {
    const before: ("바다" | "귤빛")[] = ["바다"];
    expect(toggleMood(before, "귤빛")).toEqual(["바다", "귤빛"]);
    expect(toggleMood(before, "바다")).toEqual([]);
    expect(before).toEqual(["바다"]);
  });

  it("종류마다 개수를 세고 전체도 센다", () => {
    expect(countByCategory(LIST)).toEqual({ 전체: 3, 소품샵: 1, 기념품샵: 1, 공방: 1 });
  });
});

describe("임시 데이터 (shop-samples.json)", () => {
  it("id 가 겹치지 않고, 종류·지역·분위기가 정해진 값 안에 있다", () => {
    expect(new Set(SHOPS.map((s) => s.id)).size).toBe(SHOPS.length);
    const moods = SHOP_MOODS.map((m) => m.mood);
    for (const s of SHOPS) {
      expect(SHOP_CATEGORIES, s.name).toContain(s.category);
      expect(SHOP_AREAS, s.name).toContain(s.area);
      expect(moods, s.name).toContain(s.mood);
      expect(s.items.length, s.name).toBeGreaterThan(0);
    }
  });
});
