import { afterEach, describe, expect, it, vi } from "vitest";
import { ApiError, errorMessage, getMe, getPlaces, getShops } from "./api";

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

describe("getPlaces", () => {
  it("고른 조건과 쪽 번호로 /places 를 부르고 응답을 그대로 돌려준다", async () => {
    const body = { items: [{ id: "1185434720" }], total: 549, page: 2, size: 30 };
    const fetchMock = vi.fn().mockResolvedValue(new Response(JSON.stringify(body)));
    vi.stubGlobal("fetch", fetchMock);
    expect(await getPlaces({ category: "소품샵", area: "전체 지역", q: "" }, 2)).toEqual(body);
    const url = new URL(fetchMock.mock.calls[0][0]);
    expect(url.pathname).toBe("/places");
    expect(Object.fromEntries(url.searchParams)).toEqual({ category: "소품샵", page: "2", size: "30" });
  });

  it("서버가 꺼져 있으면 status 0 인 ApiError", async () => {
    vi.stubGlobal("fetch", vi.fn().mockRejectedValue(new TypeError("Failed to fetch")));
    const error = await getPlaces({ category: "전체", area: "전체 지역", q: "" }, 1).catch((e) => e);
    expect(error).toBeInstanceOf(ApiError);
    expect(error.status).toBe(0);
  });
});

describe("getMe", () => {
  it("토큰을 Authorization: Bearer 로 보낸다", async () => {
    const fetchMock = vi.fn().mockResolvedValue(new Response(JSON.stringify({ id: "u1", email: "a@b.c" })));
    vi.stubGlobal("fetch", fetchMock);
    expect(await getMe("tok")).toEqual({ id: "u1", email: "a@b.c" });
    const [url, init] = fetchMock.mock.calls[0];
    expect(url).toMatch(/\/me$/);
    expect(init.headers).toEqual({ Authorization: "Bearer tok" });
  });

  it("토큰이 틀리면 401 ApiError 와 서버 문구", async () => {
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(new Response(JSON.stringify({ detail: "로그인이 필요합니다." }), { status: 401 })));
    const error = await getMe("bad").catch((e) => e);
    expect(error.status).toBe(401);
    expect(error.message).toBe("로그인이 필요합니다.");
  });
});
