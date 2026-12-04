// 동의 화면의 순수 계산. 화면 없이 테스트합니다.
import type { ConsentItem } from "./legal";

/** GET · PUT /me/consent 의 응답 (docs/api.md) */
export type Consent = { version: string; agreed: boolean; marketing: boolean; agreed_at: string | null };

// useAuth 의 상태와 같은 낱말입니다.
export type AuthState = "disabled" | "checking" | "signedOut" | "signedIn" | "serverError";

// idle: 로그인 전이라 아직 묻지 않음 / loading / needed: 동의 안 함 / agreed / error: 서버에서 못 읽음
export type ConsentStatus = "idle" | "loading" | "needed" | "agreed" | "error";

// 챗봇 화면이 지금 보여 줄 것: 로그인 안내 · 확인 중 · 동의 받기 · 동의 확인 실패 · 입력칸(사용 가능) · 로그인 설정/서버 문제
export type ChatGate = "login" | "checking" | "consent" | "consentError" | "ready" | "authProblem";

export function chatGate(auth: AuthState, consent: ConsentStatus): ChatGate {
  if (auth === "checking") return "checking";
  if (auth === "signedOut") return "login";
  if (auth !== "signedIn") return "authProblem"; // disabled · serverError
  if (consent === "agreed") return "ready";
  if (consent === "needed") return "consent";
  if (consent === "error") return "consentError";
  return "checking"; // idle · loading
}

/** 필수 항목을 모두 체크했을 때만 동의할 수 있습니다. checked: 항목 id → 체크 여부 */
export function canAgree(items: ConsentItem[], checked: Record<string, boolean>): boolean {
  return items.filter((item) => item.required).every((item) => checked[item.id] === true);
}
