import { describe, expect, it } from "vitest";
import { PLACE_CATEGORIES } from "@/lib/places";
import { PLACE_STYLE } from "./placeStyle";

describe("PLACE_STYLE", () => {
  it("모든 종류에 그림 판이 있고, 종류마다 색이 다르다", () => {
    const kinds = PLACE_CATEGORIES.filter((c) => c !== "전체");
    for (const kind of kinds) expect(PLACE_STYLE[kind as keyof typeof PLACE_STYLE]).toBeDefined();
    const panels = Object.values(PLACE_STYLE).map((s) => s.panel);
    expect(new Set(panels).size).toBe(panels.length);
  });

  it("색은 globals.css 의 분위기 토큰만 쓴다 (판과 글자 색이 짝)", () => {
    for (const style of Object.values(PLACE_STYLE)) {
      expect(style.panel).toMatch(/^bg-mood-[a-z]+$/);
      expect(style.ink).toBe(style.panel.replace("bg-", "text-") + "-ink");
    }
  });
});
