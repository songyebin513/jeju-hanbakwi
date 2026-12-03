import { afterEach, describe, expect, it, vi } from "vitest";
import { postChat } from "./api";
import { CHAT_MAX_TEXT, CHAT_MAX_TURNS, chatPayload, cleanInput, nearLabel, type ChatTurn } from "./chat";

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
  it("POST /chat 에 JSON 본문을 보내고 답을 그대로 돌려준다", async () => {
    const body = { mode: "ai", reply: "귤밭공방을 추천해요", places: [{ id: "103" }] };
    const fetchMock = vi.fn().mockResolvedValue(new Response(JSON.stringify(body)));
    vi.stubGlobal("fetch", fetchMock);
    const payload = { messages: [{ role: "user" as const, text: "애월 체험" }] };
    expect(await postChat(payload)).toEqual(body);
    const [url, init] = fetchMock.mock.calls[0];
    expect(new URL(url).pathname).toBe("/chat");
    expect(init.method).toBe("POST");
    expect(init.headers["Content-Type"]).toBe("application/json");
    expect(JSON.parse(init.body)).toEqual(payload);
  });

  it("가게 목록을 못 읽으면(503) 서버 문구를 그대로 쓴다", async () => {
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(new Response(JSON.stringify({ detail: "가게 목록을 불러오지 못했어요." }), { status: 503 })));
    const error = await postChat({ messages: [{ role: "user", text: "안녕" }] }).catch((e) => e);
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
