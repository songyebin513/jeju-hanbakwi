// 로그아웃 때 본인 키를 지우는 forgetOwnKey 확인. 테스트는 node 환경이라 sessionStorage 를 흉내 냅니다.
import { afterEach, describe, expect, it, vi } from "vitest";
import { forgetOwnKey } from "@/hooks/useOwnKey";

function fakeStorage(start: Record<string, string>) {
  const data = new Map(Object.entries(start));
  return {
    data,
    getItem: (k: string) => data.get(k) ?? null,
    setItem: (k: string, v: string) => void data.set(k, v),
    removeItem: (k: string) => void data.delete(k),
  };
}

afterEach(() => vi.unstubAllGlobals());

describe("forgetOwnKey", () => {
  it("로그아웃하면 이 탭에 둔 본인 Gemini 키를 지운다", () => {
    const session = fakeStorage({ "jeju-hanbakwi.gemini-key": "my-test-key", other: "keep" });
    vi.stubGlobal("window", { sessionStorage: session });
    forgetOwnKey();
    expect(session.data.has("jeju-hanbakwi.gemini-key")).toBe(false);
    expect(session.data.get("other")).toBe("keep"); // 다른 값은 건드리지 않음
  });

  it("저장소를 못 써도 죽지 않는다", () => {
    vi.stubGlobal("window", {
      get sessionStorage(): Storage {
        throw new Error("막힘");
      },
    });
    expect(() => forgetOwnKey()).not.toThrow();
  });
});
