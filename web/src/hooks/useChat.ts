"use client";

// 챗봇 대화의 상태: 쌓인 말, 답을 기다리는 중인지, 오류. 서버 호출은 lib/api.ts, 본문 만들기는 lib/chat.ts 가 맡습니다.
// 서버는 대화를 저장하지 않으므로 대화 전체를 여기서 들고 있다가 매번 보냅니다(새로 고침하면 처음부터).
import { useCallback, useEffect, useRef, useState } from "react";
import { ApiError, errorMessage, getChatQuota, postChat } from "@/lib/api";
import { chatPayload, cleanInput, type ChatLocation, type ChatTurn } from "@/lib/chat";

/**
 * location: "내 위치"를 켰으면 그 좌표(없으면 null). 말을 보낼 때마다 함께 보냅니다.
 * token: 로그인 토큰(챗봇은 로그인이 필요). ownKey: 본인 Gemini 키(없으면 "" → 서버 키로 무료 3번).
 */
export function useChat(location: ChatLocation | null = null, token: string | null = null, ownKey = "") {
  const [turns, setTurns] = useState<ChatTurn[]>([]);
  const [sending, setSending] = useState(false);
  const [error, setError] = useState("");
  // 남은 무료 횟수(모르면 null)와 "본인 키를 넣어야 함"(무료를 다 썼거나 키가 틀림)
  const [freeLeft, setFreeLeft] = useState<number | null>(null);
  const [needKey, setNeedKey] = useState(false);

  // 로그인하면 남은 무료 횟수를 한 번 물어봅니다. 실패해도 챗봇은 쓸 수 있으니 조용히 넘어갑니다.
  useEffect(() => {
    if (!token) return;
    let alive = true;
    getChatQuota(token)
      .then((quota) => alive && setFreeLeft(quota.free_left))
      .catch(() => undefined);
    return () => {
      alive = false;
    };
  }, [token]);
  // 답을 기다리는 동안 "처음부터"를 누르면 늦게 온 답을 버립니다.
  const latest = useRef(0);

  const ask = useCallback(
    async (next: ChatTurn[]) => {
      const id = ++latest.current;
      setTurns(next);
      setSending(true);
      setError("");
      try {
        if (!token) throw new ApiError(401, "로그인이 필요합니다.");
        const body = await postChat(chatPayload(next, location), token, ownKey);
        if (id !== latest.current) return;
        setTurns([...next, { role: "model", text: body.reply, places: body.places, mode: body.mode, near: body.near }]);
        setFreeLeft(body.free_left);
        setNeedKey(false);
      } catch (e) {
        if (id !== latest.current) return;
        // 보낸 말은 화면에 남기고 오류와 "다시 보내기"를 보여 줍니다.
        setError(errorMessage(e));
        // 403: 무료를 다 씀, 400: 본인 키가 틀림 → 키 입력칸을 엽니다. (키를 넣고 "다시 보내기")
        if (e instanceof ApiError && (e.status === 403 || e.status === 400)) {
          setNeedKey(true);
          if (e.status === 403) setFreeLeft(0);
        }
      } finally {
        if (id === latest.current) setSending(false);
      }
    },
    [location, token, ownKey],
  );

  /** 새 말 보내기. 앞선 말이 실패했으면 그 말은 버리고 새 말로 바꿉니다. 보냈으면 true. */
  const send = useCallback(
    (text: string) => {
      const clean = cleanInput(text);
      if (!clean || sending) return false;
      const base = error ? turns.slice(0, -1) : turns;
      void ask([...base, { role: "user", text: clean }]);
      return true;
    },
    [ask, error, sending, turns],
  );

  /** 실패한 마지막 말을 그대로 다시 보냅니다. */
  const retry = useCallback(() => void ask(turns), [ask, turns]);

  const reset = useCallback(() => {
    latest.current++;
    setTurns([]);
    setSending(false);
    setError("");
  }, []);

  return { turns, sending, error, freeLeft, needKey, send, retry, reset };
}
