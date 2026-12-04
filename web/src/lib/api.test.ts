import { afterEach, describe, expect, it, vi } from "vitest";
import { ApiError, deleteMe, errorMessage, getAreaCounts, getMe, getNearbyPlaces, getPlaces } from "./api";

afterEach(() => vi.unstubAllGlobals());

const ALL = { category: "전체", area: "전체 지역", q: "" };

describe("요청 오류 처리 (모든 요청이 지나가는 request)", () => {
  it("서버가 꺼져 있으면 status 0 인 ApiError 와 안내 문구", async () => {
    vi.stubGlobal("fetch", vi.fn().mockRejectedValue(new TypeError("Failed to fetch")));
    const error = await getPlaces(ALL, 1).catch((e) => e);
    expect(error).toBeInstanceOf(ApiError);
    expect(error.status).toBe(0);
    expect(errorMessage(error)).toContain("서버에 연결할 수 없어요");
  });

  it("서버 오류는 detail 문구를 쓴다", async () => {
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(new Response(JSON.stringify({ detail: "DB 오류" }), { status: 500 })));
    const error = await getPlaces(ALL, 1).catch((e) => e);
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
});

describe("getAreaCounts (지역 지도)", () => {
  it("종류 · 이름만 보내고('전체' · 빈 검색어는 빼고) 지역별 개수를 돌려준다", async () => {
    const body = { items: [{ area: "제주시 애월읍", count: 3 }], total: 3 };
    // 부를 때마다 새 응답을 만듭니다 (응답 본문은 한 번만 읽을 수 있음)
    const fetchMock = vi.fn().mockImplementation(async () => new Response(JSON.stringify(body)));
    vi.stubGlobal("fetch", fetchMock);
    expect(await getAreaCounts("전체", "  ")).toEqual(body);
    expect(new URL(fetchMock.mock.calls[0][0]).search).toBe("");
    await getAreaCounts("공방", " 귤 ");
    const url = new URL(fetchMock.mock.calls[1][0]);
    expect(url.pathname).toBe("/places/areas");
    expect(Object.fromEntries(url.searchParams)).toEqual({ category: "공방", q: "귤" });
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

describe("getNearbyPlaces (시트의 이 근처 다른 가게)", () => {
  const place = { id: "101", name: "귤빛소품", category: "소품샵", area: "제주시 애월읍", kakao_category: "", address: "", kakao_url: "" } as const;

  it("가게 좌표로 /places/nearby 를 부른다", async () => {
    const fetchMock = vi.fn().mockResolvedValue(new Response(JSON.stringify({ items: [], total: 0 })));
    vi.stubGlobal("fetch", fetchMock);
    await getNearbyPlaces({ ...place, lat: 33.46, lng: 126.31 });
    const url = new URL(fetchMock.mock.calls[0][0]);
    expect(url.pathname).toBe("/places/nearby");
    expect(url.searchParams.get("exclude")).toBe("101");
  });

  it("좌표가 없으면 서버를 부르지 않고 빈 목록", async () => {
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);
    expect(await getNearbyPlaces(place)).toEqual({ items: [], total: 0 });
    expect(fetchMock).not.toHaveBeenCalled();
  });
});

describe("deleteMe: 계정 삭제", () => {
  it("DELETE /me 를 토큰과 함께 보내고, 204(본문 없음)여도 성공으로 끝난다", async () => {
    const fetchMock = vi.fn().mockResolvedValue(new Response(null, { status: 204 }));
    vi.stubGlobal("fetch", fetchMock);
    await expect(deleteMe("tok")).resolves.toBeUndefined();
    const [url, init] = fetchMock.mock.calls[0];
    expect(String(url)).toMatch(/\/me$/);
    expect(init.method).toBe("DELETE");
    expect(init.headers.Authorization).toBe("Bearer tok");
    expect(init.body).toBeUndefined();
  });

  it("서버가 지우지 못하면(503) 서버의 문구를 오류로 낸다", async () => {
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(new Response(JSON.stringify({ detail: "계정을 지우지 못했어요." }), { status: 503 })));
    const error = await deleteMe("tok").catch((e) => e);
    expect(error.status).toBe(503);
    expect(error.message).toBe("계정을 지우지 못했어요.");
  });
});
