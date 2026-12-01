import { describe, expect, it } from "vitest";
import { displayName } from "./auth";

describe("displayName", () => {
  it("이메일의 @ 앞부분을 보여 준다", () => {
    expect(displayName("jeju.trip@example.com")).toBe("jeju.trip");
  });

  it("길면 12자에서 자르고 … 를 붙인다", () => {
    expect(displayName("averyveryverylongname@example.com")).toBe("averyveryver…");
  });

  it("이메일이 없거나 비면 '나'", () => {
    expect(displayName(null)).toBe("나");
    expect(displayName(undefined)).toBe("나");
    expect(displayName("  ")).toBe("나");
  });
});
