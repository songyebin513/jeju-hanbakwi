"use client";

// 챗봇 대화의 상태: 쌓인 말, 답을 기다리는 중인지, 오류. 서버 호출은 lib/api.ts, 본문 만들기는 lib/chat.ts 가 맡습니다.
// 서버는 대화를 저장하지 않으므로 대화 전체를 여기서 들고 있다가 매번 보냅니다(새로 고침하면 처음부터).
import { useCallback, useRef, useState } from "react";
import { errorMessage, postChat } from "@/lib/api";
import { chatPayload, cleanInput, type ChatLocation, type ChatTurn } from "@/lib/chat";

/** location: "내 위치"를 켰으면 그 좌표(없으면 null). 말을 보낼 때마다 함께 보냅니다. */
export function useChat(location: ChatLocation | null = null) {
  const [turns, setTurns] = useState<ChatTurn[]>([]);
  const [sending, setSending] = useState(false);
  const [error, setError] = useState("");
  // 답을 기다리는 동안 "처음부터"를 누르면 늦게 온 답을 버립니다.
  const latest = useRef(0);

  const ask = useCallback(
    async (next: ChatTurn[]) => {
      const id = ++latest.current;
      setTurns(next);
      setSending(true);
      setError("");
      try {
        const body = await postChat(chatPayload(next, location));
        if (id !== latest.current) return;
        setTurns([...next, { role: "model", text: body.reply, places: body.places, mode: body.mode, near: body.near }]);
      } catch (e) {
        if (id !== latest.current) return;
        // 보낸 말은 화면에 남기고 오류와 "다시 보내기"를 보여 줍니다.
        setError(errorMessage(e));
      } finally {
        if (id === latest.current) setSending(false);
      }
    },
    [location],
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

  return { turns, sending, error, send, retry, reset };
}
