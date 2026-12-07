import { describe, expect, it } from "vitest";
import { applyBody, canApply, defaultSelected, opLabel, resultSummary, type AiAction } from "./adminAi";

const base: AiAction = { op: "hide", place_id: "1", place_name: "가", summary: "", fields: null, problem: null, warning: null };
const actions: AiAction[] = [
  base,
  { ...base, op: "update", place_id: "2", fields: { address: "새 주소" } },
  { ...base, op: "create", place_id: null, fields: { name: "새" }, warning: "같은 이름이 있어요" },
  { ...base, op: "hide", place_id: null, problem: "찾지 못했어요" },
];

describe("adminAi", () => {
  it("문제가 있는 안은 적용할 수 없다", () => {
    expect(actions.map(canApply)).toEqual([true, true, true, false]);
  });
  it("처음 체크: 문제 · 경고 없는 안만", () => {
    expect(defaultSelected(actions)).toEqual([0, 1]);
  });
  it("체크한 안만 보내고, 문제 있는 안은 체크해도 뺀다", () => {
    expect(applyBody(actions, [1, 2, 3]).actions).toEqual([
      { op: "update", place_id: "2", fields: { address: "새 주소" } },
      { op: "create", place_id: null, fields: { name: "새" } },
    ]);
    expect(applyBody(actions, []).actions).toEqual([]);
  });
  it("한 번에 10개까지만 보낸다", () => {
    const many = Array.from({ length: 15 }, () => base);
    expect(applyBody(many, many.map((_, i) => i)).actions).toHaveLength(10);
  });
  it("이름표와 결과 요약", () => {
    expect(opLabel("create")).toBe("추가");
    expect(opLabel("add_item")).toBe("물품 추가");
    expect(opLabel("edit_item")).toBe("물품 고치기");
    expect(resultSummary([{ op: "hide", place_id: "1", ok: true, error: null }])).toBe("1개를 적용했어요.");
    expect(
      resultSummary([
        { op: "hide", place_id: "1", ok: true, error: null },
        { op: "hide", place_id: "2", ok: false, error: "x" },
      ]),
    ).toBe("2개 중 1개 적용, 1개 실패했어요.");
  });
});
