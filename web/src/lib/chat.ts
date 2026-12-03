// 가게 추천 챗봇(POST /chat)의 자료 모양과 순수 함수입니다. 주소·응답 모양은 docs/api.md 를 따릅니다.
import type { Place } from "./places";

/** user: 방문객, model: 챗봇 (Gemini 의 이름을 그대로 씁니다) */
export type ChatRole = "user" | "model";

/** 화면에 쌓이는 말 한 개. 챗봇의 말에는 추천 가게와 방식(ai · rule)이 붙습니다. */
export type ChatTurn = { role: ChatRole; text: string; places?: Place[]; mode?: "ai" | "rule"; near?: ChatNear | null };

/** 방문객이 켠 "내 위치". 서버는 거리를 재는 데만 쓰고 저장하지 않습니다. */
export type ChatLocation = { lat: number; lng: number };
/** 챗봇이 거리를 잰 기준점: 말 속 관광지 또는 내 위치 */
export type ChatNear = { name: string; kind: "landmark" | "location" };

export type ChatRequest = { messages: { role: ChatRole; text: string }[]; location?: ChatLocation };
export type ChatReply = { mode: "ai" | "rule"; reply: string; near?: ChatNear | null; places: Place[] };

// 서버의 약속: 말은 1~20개, 한 말은 1~500자
export const CHAT_MAX_TURNS = 20;
export const CHAT_MAX_TEXT = 500;

/** 입력칸의 글 → 보낼 글. 앞뒤 빈칸을 지우고 500자로 자릅니다. 빈 글이면 "" */
export function cleanInput(text: string): string {
  return text.trim().slice(0, CHAT_MAX_TEXT);
}

/**
 * 쌓인 대화 → 서버에 보낼 본문. 최근 20개만 보내고(서버 한도), 첫 말이 방문객이 되도록 앞쪽 챗봇 말은 뺍니다.
 * 가게 카드(places)는 화면용이라 보내지 않습니다. 내 위치를 켰을 때만 location 을 붙입니다.
 */
export function chatPayload(turns: ChatTurn[], location?: ChatLocation | null): ChatRequest {
  let recent = turns.slice(-CHAT_MAX_TURNS);
  while (recent.length > 0 && recent[0].role !== "user") recent = recent.slice(1);
  const messages = recent.map((t) => ({ role: t.role, text: t.text.slice(0, CHAT_MAX_TEXT) }));
  return location ? { messages, location: { lat: location.lat, lng: location.lng } } : { messages };
}

/** 기준점 칩 글: 관광지면 "성산일출봉 기준", 내 위치면 "내 위치 기준" */
export function nearLabel(near: ChatNear): string {
  return `${near.name} 기준`;
}
