// 서버(FastAPI)와 통하는 유일한 문입니다.
// 화면은 fetch 를 직접 부르지 않고 여기 함수만 씁니다. 주소·응답 모양은 docs/api.md 를 따릅니다.
import { adminPlacesQuery, type AdminPlacePage, type AdminUser, type AdminUserPage, type PlacePayload } from "./admin";
import type { PhotoPayload } from "./adminPhoto";
import type { AiApplyBody, AiApplyResult, AiProposal } from "./adminAi";
import type { ChatQuota, ChatReply, ChatRequest } from "./chat";
import type { Consent } from "./consent";
import { nearbyQuery, placesQuery, type NearbyList, type Place, type PlaceFilter, type PlacePage } from "./places";

export const API_URL = (process.env.NEXT_PUBLIC_API_URL || "http://localhost:8000").replace(/\/$/, "");

/** 서버가 오류를 돌려줬을 때(또는 서버에 닿지 못했을 때) 던지는 오류. */
export class ApiError extends Error {
  status: number; // 서버에 닿지 못했으면 0
  constructor(status: number, message: string) {
    super(message);
    this.name = "ApiError";
    this.status = status;
  }
}

/** 화면에 보여 줄 오류 문구를 만듭니다. */
export function errorMessage(error: unknown): string {
  if (error instanceof ApiError) return error.message;
  return "알 수 없는 오류가 났어요. 잠시 뒤 다시 시도해 주세요.";
}

/** GET /me 의 응답: 서버가 토큰을 확인해 준 사용자 */
export type Me = { id: string; email: string | null };

// 모든 요청이 지나가는 한 곳. 오류 처리를 여기서 한 번만 합니다.
// token 이 있으면 Authorization: Bearer 로 보냅니다(로그인이 필요한 주소). body 가 있으면 JSON 으로 POST(method 로 PUT 도 가능)합니다.
// extra: 더 붙일 헤더(챗봇의 본인 Gemini 키 등)
async function request<T>(
  path: string,
  token?: string,
  body?: unknown,
  extra?: Record<string, string>,
  method: "POST" | "PUT" | "DELETE" = "POST",
): Promise<T> {
  const headers: Record<string, string> = { ...extra };
  if (token) headers.Authorization = `Bearer ${token}`;
  if (body !== undefined) headers["Content-Type"] = "application/json";
  const init: RequestInit | undefined =
    body !== undefined
      ? { method, headers, body: JSON.stringify(body) }
      : method === "DELETE"
        ? { method, headers }
        : token
          ? { headers }
          : undefined;
  let response: Response;
  try {
    response = await fetch(`${API_URL}${path}`, init);
  } catch {
    // 서버가 꺼져 있거나 주소가 틀리면 fetch 자체가 실패합니다.
    throw new ApiError(0, "서버에 연결할 수 없어요. 서버가 켜져 있는지 확인해 주세요.");
  }
  if (!response.ok) {
    let detail = `요청에 실패했어요 (${response.status})`;
    try {
      const data = await response.json();
      // 서버 오류는 { "detail": "설명" } 모양입니다.
      if (typeof data?.detail === "string") detail = data.detail;
    } catch {
      /* 본문이 JSON 이 아니면 기본 문구를 씁니다 */
    }
    throw new ApiError(response.status, detail);
  }
  // 204(본문 없음): 계정 삭제
  if (response.status === 204) return undefined as T;
  return (await response.json()) as T;
}

/** 카카오맵에서 모은 실제 가게. 549곳이라 서버가 거르고 커서 방식으로 나눠 줍니다. cursor 는 처음엔 null, 이어 받을 때는 앞 응답의 next_cursor. */
export function getPlaces(filter: PlaceFilter, cursor: string | null, size?: number): Promise<PlacePage> {
  return request<PlacePage>(`/places${placesQuery(filter, cursor, size)}`);
}

/** 이 가게에서 가까운 다른 가게(직선 거리 순). 좌표가 없는 가게면 서버를 부르지 않고 빈 목록. */
export async function getNearbyPlaces(place: Place): Promise<NearbyList> {
  const query = nearbyQuery(place);
  if (!query) return { items: [], total: 0 };
  return request<NearbyList>(`/places/nearby${query}`);
}

/** 지역 지도: 13개 지역의 가게 수(0곳 포함). 종류 · 이름 조건만 쓰고 지역은 거르지 않습니다. */
export type AreaCount = { area: string; count: number };
export async function getAreaCounts(category: string, q: string): Promise<{ items: AreaCount[]; total: number }> {
  const params = new URLSearchParams();
  if (category && category !== "전체") params.set("category", category);
  if (q.trim()) params.set("q", q.trim());
  const text = params.toString();
  return request<{ items: AreaCount[]; total: number }>(`/places/areas${text ? `?${text}` : ""}`);
}

/**
 * 관리자용 가게 목록 · 검색(관리자 로그인 필요). 공개 목록과 같은 조건(종류 · 지역 · 이름)에 쪽 크기만 20.
 * 오류: 401 로그인 필요, 403 관리자가 아님.
 */
export function adminGetPlaces(token: string, filter: { category: string; q: string }, page: number): Promise<AdminPlacePage> {
  return request<AdminPlacePage>(`/admin/places${adminPlacesQuery(filter, page)}`, token);
}

/** 가게 추가(id 없음) 또는 고치기(id 있음). 오류: 403 관리자가 아님, 404 없는 가게, 422 허용하지 않는 값. */
export function adminSavePlace(token: string, payload: PlacePayload, id?: string): Promise<Place> {
  return id
    ? request<Place>(`/admin/places/${encodeURIComponent(id)}`, token, payload, undefined, "PUT")
    : request<Place>("/admin/places", token, payload);
}

/** 가게를 지우지 않고 숨기거나(true) 다시 보이게(false) 합니다. 숨긴 가게는 공개 화면에서 빠집니다. */
export function adminSetHidden(token: string, id: string, hidden: boolean): Promise<Place> {
  return request<Place>(`/admin/places/${encodeURIComponent(id)}/hidden`, token, { hidden }, undefined, "PUT");
}

/** 관리자: 가게 사진 올리기 · 바꾸기 (가게 제공 · 직접 촬영만, 3MB 이하) */
export function adminUploadPhoto(token: string, id: string, payload: PhotoPayload): Promise<Place> {
  return request<Place>(`/admin/places/${encodeURIComponent(id)}/photo`, token, payload, undefined, "PUT");
}

/** 관리자: 가게 사진 빼기 (가게는 그대로) */
export function adminRemovePhoto(token: string, id: string): Promise<Place> {
  return request<Place>(`/admin/places/${encodeURIComponent(id)}/photo`, token, undefined, undefined, "DELETE");
}

/** 관리자 AI: 말로 시킨 일을 변경안으로 받습니다(DB 는 안 바뀜). 오류: 403 관리자가 아님, 503 AI 가 답하지 못함. */
export function adminAiPropose(token: string, message: string): Promise<AiProposal> {
  return request<AiProposal>("/admin/ai/propose", token, { message });
}

/** 관리자가 고른 변경안을 반영합니다. 안마다 성공 · 실패가 따로 옵니다. */
export function adminAiApply(token: string, body: AiApplyBody): Promise<{ results: AiApplyResult[] }> {
  return request<{ results: AiApplyResult[] }>("/admin/ai/apply", token, body);
}

/** 관리자용 사용자 목록 · 이메일 검색(관리자 로그인 필요). 가입이 늦은 순, 20명씩. suspendedOnly: 정지된 사용자만. */
export function adminGetUsers(token: string, q: string, suspendedOnly: boolean, page: number): Promise<AdminUserPage> {
  const params = new URLSearchParams({ page: String(page), size: "20" });
  if (q.trim()) params.set("q", q.trim());
  if (suspendedOnly) params.set("suspended_only", "true");
  return request<AdminUserPage>(`/admin/users?${params.toString()}`, token);
}

/** 사용자를 지우지 않고 이용 정지(true) · 해제(false). reason 은 정지할 때만. 오류: 404 없는 사용자, 409 정지할 수 없는 대상(자신 · 다른 관리자). */
export function adminSetSuspension(token: string, id: string, suspended: boolean, reason = ""): Promise<AdminUser> {
  return request<AdminUser>(`/admin/users/${encodeURIComponent(id)}/suspension`, token, { suspended, reason }, undefined, "PUT");
}

/** 로그인한 나. token 은 구글 로그인 뒤 Supabase 가 준 access_token 입니다. 틀리거나 만료됐으면 401 ApiError. */
export function getMe(token: string): Promise<Me> {
  return request<Me>("/me", token);
}

/**
 * 가게 추천 챗봇(로그인 필요). 대화 전체를 보내면 답 글과 DB 에 있는 가게 0~5곳이 옵니다(서버는 대화를 저장하지 않음).
 * ownKey: 무료 3번을 다 쓴 뒤 쓰는 방문객 본인 Gemini 키. 있을 때만 X-Gemini-Key 헤더로 보냅니다.
 * 오류: 401 로그인 필요, 403 무료를 다 씀(본인 키 필요), 400 본인 키가 틀림, 429 너무 자주 보냄.
 */
export function postChat(payload: ChatRequest, token: string, ownKey = ""): Promise<ChatReply> {
  return request<ChatReply>("/chat", token, payload, ownKey ? { "X-Gemini-Key": ownKey } : undefined);
}

/** 챗봇 무료 횟수가 몇 번 남았는지(로그인 필요). */
export function getChatQuota(token: string): Promise<ChatQuota> {
  return request<ChatQuota>("/chat/quota", token);
}

/** 개인정보 동의 상태(로그인 필요). 서버가 요구하는 문서 버전에 동의했는지 알려 줍니다. */
export function getConsent(token: string): Promise<Consent> {
  return request<Consent>("/me/consent", token);
}

/**
 * 필수 동의에 체크한 뒤 동의를 저장합니다(로그인 필요). version 은 화면이 보여 준 문서 버전(lib/legal.ts)입니다.
 * 오류: 401 로그인 필요, 409 문서 버전이 서버와 다름(화면을 새로 고쳐야 함).
 */
export function putConsent(token: string, version: string, marketing: boolean): Promise<Consent> {
  return request<Consent>("/me/consent", token, { version, marketing }, undefined, "PUT");
}

/**
 * 계정 삭제(로그인 필요). 성공하면 204 라 아무것도 돌려주지 않습니다. 사용 기록 · 동의 기록도 함께 지워지고 되돌릴 수 없습니다.
 * 오류: 401 로그인 필요, 503 로그인 서비스가 지우지 못함.
 */
export function deleteMe(token: string): Promise<void> {
  return request<void>("/me", token, undefined, undefined, "DELETE");
}
