import { afterEach, describe, expect, it, vi } from "vitest";
import { ApiError, deleteMe, errorMessage, getAreaCounts, getMe, getNearbyPlaces, getPlaces } from "./api";

afterEach(() => vi.unstubAllGlobals());

const ALL = { category: "전체", area: "전체 지역", q: "" };

describe("요청 오류 처리 (모든 요청이 지나가는 request)", () => {
  it("서버가 꺼져 있으면 status 0 인 ApiError 와 안내 문구", async () => {
    vi.stubGlobal("fetch", vi.fn().mockRejectedValue(new TypeError("Failed to fetch")));
    const error = await getPlaces(ALL, null).catch((e) => e);
    expect(error).toBeInstanceOf(ApiError);
    expect(error.status).toBe(0);
    expect(errorMessage(error)).toContain("서버에 연결할 수 없어요");
  });

  it("서버 오류는 detail 문구를 쓴다", async () => {
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(new Response(JSON.stringify({ detail: "DB 오류" }), { status: 500 })));
    const error = await getPlaces(ALL, null).catch((e) => e);
    expect(error.status).toBe(500);
    expect(error.message).toBe("DB 오류");
  });
});

describe("getPlaces (커서 방식)", () => {
  it("처음 요청은 cursor 없이 보내고 응답을 그대로 돌려준다", async () => {
    const body = { items: [{ id: "1185434720" }], total: 549, next_cursor: "abc", size: 30 };
    const fetchMock = vi.fn().mockResolvedValue(new Response(JSON.stringify(body)));
    vi.stubGlobal("fetch", fetchMock);
    expect(await getPlaces({ category: "소품샵", area: "전체 지역", q: "" }, null)).toEqual(body);
    const url = new URL(fetchMock.mock.calls[0][0]);
    expect(url.pathname).toBe("/places");
    expect(Object.fromEntries(url.searchParams)).toEqual({ category: "소품샵", size: "30" }); // cursor 도 page 도 없음
  });

  it("이어 받을 때는 받은 next_cursor 를 그대로 보내고 같은 검색어 · 종류 · 지역을 붙인다", async () => {
    const fetchMock = vi.fn().mockResolvedValue(new Response(JSON.stringify({ items: [], total: 0, next_cursor: null, size: 30 })));
    vi.stubGlobal("fetch", fetchMock);
    await getPlaces({ category: "공방", area: "제주시 애월읍", q: "귤" }, "eyJ4IjoxfQ");
    const params = Object.fromEntries(new URL(fetchMock.mock.calls[0][0]).searchParams);
    expect(params).toEqual({ category: "공방", area: "제주시 애월읍", q: "귤", cursor: "eyJ4IjoxfQ", size: "30" });
  });

  it("가짜 서버를 끝까지 따라가면(next_cursor 가 null 이 될 때까지) 전체가 겹침 · 빠짐 없이 온다", async () => {
    const all = Array.from({ length: 70 }, (_, i) => ({ id: String(i + 1) }));
    // 서버 흉내: cursor 는 "마지막으로 보낸 번호", size 만큼 자르고 더 남았을 때만 next_cursor
    const fetchMock = vi.fn(async (input: string) => {
      const p = new URL(input).searchParams;
      const after = p.get("cursor") ? Number(p.get("cursor")) : 0;
      const size = Number(p.get("size"));
      const items = all.slice(after, after + size);
      const more = after + size < all.length;
      return new Response(JSON.stringify({ items, total: all.length, next_cursor: more ? String(after + size) : null, size }));
    });
    vi.stubGlobal("fetch", fetchMock);
    const ids: string[] = [];
    let cursor: string | null = null;
    let calls = 0;
    do {
      const body = await getPlaces(ALL, cursor);
      ids.push(...body.items.map((p) => p.id));
      cursor = body.next_cursor;
      calls += 1;
    } while (cursor && calls < 20);
    expect(calls).toBe(3); // 30 + 30 + 10
    expect(ids).toEqual(all.map((p) => p.id));
    expect(cursor).toBeNull();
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
