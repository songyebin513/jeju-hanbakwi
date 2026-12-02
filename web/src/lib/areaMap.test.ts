import { describe, expect, it } from "vitest";
import { AREA_SPOTS, bubbleSize, MAP_HEIGHT, MAP_WIDTH, spotPercent, toMap } from "./areaMap";
import { PLACE_AREAS } from "./places";

describe("AREA_SPOTS", () => {
  it("지역 칩(전체 지역 제외)과 같은 13곳, 같은 순서", () => {
    expect(AREA_SPOTS.map((s) => s.area)).toEqual(PLACE_AREAS.slice(1));
  });

  it("모든 자리가 지도 그림 안에 있다", () => {
    for (const spot of AREA_SPOTS) {
      const { x, y } = toMap(spot.lat, spot.lng);
      expect(x).toBeGreaterThan(0);
      expect(x).toBeLessThan(MAP_WIDTH);
      expect(y).toBeGreaterThan(0);
      expect(y).toBeLessThan(MAP_HEIGHT);
    }
  });

  it("북쪽(제주시)은 위, 남쪽(서귀포시)은 아래, 서쪽(한경)은 왼쪽, 동쪽(성산)은 오른쪽", () => {
    const at = (area: string) => {
      const spot = AREA_SPOTS.find((s) => s.area === area)!;
      return spotPercent(spot.lat, spot.lng);
    };
    expect(at("제주시 시내").top).toBeLessThan(at("서귀포시 시내").top);
    expect(at("제주시 한경면").left).toBeLessThan(at("서귀포시 성산읍").left);
  });
});

describe("bubbleSize", () => {
  it("0곳은 가장 작게, 가장 많은 곳은 가장 크게, 그 사이는 넓이 비례", () => {
    expect(bubbleSize(0, 100)).toBe(14);
    expect(bubbleSize(100, 100)).toBe(46);
    expect(bubbleSize(25, 100)).toBe(30); // sqrt(0.25) = 0.5 → 14 + 32 × 0.5
    expect(bubbleSize(5, 0)).toBe(14); // 모두 0곳일 때
  });
});
