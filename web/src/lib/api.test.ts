import { afterEach, describe, expect, it, vi } from "vitest";
import { ApiError, errorMessage, getShops } from "./api";

afterEach(() => vi.unstubAllGlobals());

describe("getShops", () => {
  it("서버의 items 를 그대로 돌려준다", async () => {
    const fetchMock = vi.fn().mockResolvedValue(new Response(JSON.stringify({ items: [{ id: "shop-01" }], total: 1 })));
    vi.stubGlobal("fetch", fetchMock);
    expect(await getShops()).toEqual([{ id: "shop-01" }]);
    expect(fetchMock.mock.calls[0][0]).toMatch(/\/shops$/);
  });

  it("서버가 꺼져 있으면 status 0 인 ApiError 를 던진다", async () => {
    vi.stubGlobal("fetch", vi.fn().mockRejectedValue(new TypeError("Failed to fetch")));
    const error = await getShops().catch((e) => e);
    expect(error).toBeInstanceOf(ApiError);
    expect(error.status).toBe(0);
    expect(errorMessage(error)).toContain("서버에 연결할 수 없어요");
  });

  it("서버 오류는 detail 문구를 쓴다", async () => {
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(new Response(JSON.stringify({ detail: "DB 오류" }), { status: 500 })));
    const error = await getShops().catch((e) => e);
    expect(error.status).toBe(500);
    expect(error.message).toBe("DB 오류");
  });
});
