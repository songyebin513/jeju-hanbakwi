import { afterEach, describe, expect, it, vi } from "vitest";
import { getChatQuota, postChat } from "./api";
import {
  CHAT_MAX_TEXT,
  CHAT_MAX_TURNS,
  chatPayload,
  cleanInput,
  cleanKey,
  maskKey,
  nearLabel,
  quotaLabel,
  type ChatTurn,
} from "./chat";

afterEach(() => vi.unstubAllGlobals());

describe("cleanInput", () => {
  it("앞뒤 빈칸을 지우고 500자로 자른다", () => {
    expect(cleanInput("  애월 소품  ")).toBe("애월 소품");
    expect(cleanInput("   ")).toBe("");
    expect(cleanInput("가".repeat(600))).toHaveLength(CHAT_MAX_TEXT);
  });
});

describe("chatPayload", () => {
  it("role · text 만 보내고 가게 카드는 뺀다", () => {
    const turns: ChatTurn[] = [
      { role: "user", text: "애월" },
      { role: "model", text: "공방이요", mode: "ai", places: [] },
      { role: "user", text: "더 알려 줘" },
    ];
    expect(chatPayload(turns)).toEqual({
      messages: [
        { role: "user", text: "애월" },
        { role: "model", text: "공방이요" },
        { role: "user", text: "더 알려 줘" },
      ],
    });
  });

  it("최근 20개만 보내고, 맨 앞이 챗봇 말이면 뺀다", () => {
    const turns: ChatTurn[] = Array.from({ length: 25 }, (_, i) => ({ role: i % 2 === 0 ? "user" : "model", text: `말 ${i}` }));
    const { messages } = chatPayload(turns);
    // 마지막 20개(5~24)의 맨 앞 5번은 챗봇 말이라 빠지고 6번부터
    expect(messages).toHaveLength(CHAT_MAX_TURNS - 1);
    expect(messages[0]).toEqual({ role: "user", text: "말 6" });
    expect(messages.at(-1)).toEqual({ role: "user", text: "말 24" });
  });
});

describe("postChat", () => {
  it("POST /chat 에 JSON 본문과 로그인 토큰을 보내고 답을 그대로 돌려준다", async () => {
    const body = { mode: "ai", reply: "귤밭공방을 추천해요", places: [{ id: "103" }], free_left: 2 };
    const fetchMock = vi.fn().mockResolvedValue(new Response(JSON.stringify(body)));
    vi.stubGlobal("fetch", fetchMock);
    const payload = { messages: [{ role: "user" as const, text: "애월 체험" }] };
    expect(await postChat(payload, "tok")).toEqual(body);
    const [url, init] = fetchMock.mock.calls[0];
    expect(new URL(url).pathname).toBe("/chat");
    expect(init.method).toBe("POST");
    expect(init.headers["Content-Type"]).toBe("application/json");
    expect(init.headers.Authorization).toBe("Bearer tok");
    expect(init.headers["X-Gemini-Key"]).toBeUndefined(); // 본인 키가 없으면 보내지 않음
    expect(JSON.parse(init.body)).toEqual(payload);
  });

  it("본인 키가 있으면 X-Gemini-Key 헤더로 보낸다 (본문 · 주소에는 넣지 않음)", async () => {
    const fetchMock = vi.fn().mockResolvedValue(new Response(JSON.stringify({ mode: "ai", reply: "", places: [], free_left: 0 })));
    vi.stubGlobal("fetch", fetchMock);
    await postChat({ messages: [{ role: "user", text: "안녕" }] }, "tok", "AIzaMyKey");
    const [url, init] = fetchMock.mock.calls[0];
    expect(init.headers["X-Gemini-Key"]).toBe("AIzaMyKey");
    expect(url).not.toContain("AIzaMyKey");
    expect(init.body).not.toContain("AIzaMyKey");
  });

  it("무료를 다 쓰면(403) 상태 번호와 서버 문구를 준다", async () => {
    const detail = "무료 3번을 모두 썼어요. 본인 Gemini API 키를 넣으면 계속 쓸 수 있어요.";
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(new Response(JSON.stringify({ detail }), { status: 403 })));
    const error = await postChat({ messages: [{ role: "user", text: "안녕" }] }, "tok").catch((e) => e);
    expect(error.status).toBe(403);
    expect(error.message).toBe(detail);
  });

  it("가게 목록을 못 읽으면(503) 서버 문구를 그대로 쓴다", async () => {
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(new Response(JSON.stringify({ detail: "가게 목록을 불러오지 못했어요." }), { status: 503 })));
    const error = await postChat({ messages: [{ role: "user", text: "안녕" }] }, "tok").catch((e) => e);
    expect(error.status).toBe(503);
    expect(error.message).toBe("가게 목록을 불러오지 못했어요.");
  });
});

describe("내 위치 · 기준점", () => {
  const turns: ChatTurn[] = [{ role: "user", text: "근처 소품샵" }];

  it("내 위치를 켰을 때만 location 을 붙인다", () => {
    expect(chatPayload(turns)).toEqual({ messages: [{ role: "user", text: "근처 소품샵" }] });
    expect(chatPayload(turns, null)).not.toHaveProperty("location");
    expect(chatPayload(turns, { lat: 33.5, lng: 126.5 }).location).toEqual({ lat: 33.5, lng: 126.5 });
  });

  it("기준점 칩 글", () => {
    expect(nearLabel({ name: "성산일출봉", kind: "landmark" })).toBe("성산일출봉 기준");
    expect(nearLabel({ name: "내 위치", kind: "location" })).toBe("내 위치 기준");
  });
});

describe("무료 횟수 · 본인 키", () => {
  it("GET /chat/quota 에 토큰을 보낸다", async () => {
    const fetchMock = vi.fn().mockResolvedValue(new Response(JSON.stringify({ free_limit: 3, free_left: 1 })));
    vi.stubGlobal("fetch", fetchMock);
    expect(await getChatQuota("tok")).toEqual({ free_limit: 3, free_left: 1 });
    const [url, init] = fetchMock.mock.calls[0];
    expect(new URL(url).pathname).toBe("/chat/quota");
    expect(init.headers.Authorization).toBe("Bearer tok");
  });

  it("cleanKey: 빈칸 · 줄바꿈을 지우고, 100자를 넘으면 키가 아니다", () => {
    expect(cleanKey("  AIza abc\n ")).toBe("AIzaabc");
    expect(cleanKey("   ")).toBe("");
    expect(cleanKey("k".repeat(101))).toBe("");
  });

  it("maskKey: 앞뒤 4자만 보인다", () => {
    expect(maskKey("AIzaSyABCDEFGH1234")).toBe("AIza…1234");
    expect(maskKey("short")).toBe("•••••");
  });

  it("quotaLabel: 본인 키 > 남은 무료 > 모름", () => {
    expect(quotaLabel(2, false)).toBe("무료 2번 남음");
    expect(quotaLabel(0, false)).toBe("무료를 모두 썼어요");
    expect(quotaLabel(0, true)).toBe("내 Gemini 키로 묻는 중");
    expect(quotaLabel(null, false)).toBe("");
  });
});
