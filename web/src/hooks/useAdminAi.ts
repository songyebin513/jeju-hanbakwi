"use client";

// 관리자 AI 도우미의 상태: 말 → (AI) 변경안 → 관리자가 고름 → 적용 → 결과.
// 흐름: idle → asking → proposed → applying → done (실패는 error). 버튼을 빠르게 두 번 눌러도 한 번만 보냅니다(busy).
import { useCallback, useRef, useState } from "react";
import { adminAiApply, adminAiPropose, errorMessage } from "@/lib/api";
import { applyBody, defaultSelected, AI_MESSAGE_MAX, type AiAction, type AiApplyResult } from "@/lib/adminAi";

type Status = "idle" | "asking" | "proposed" | "applying" | "done" | "error";

export function useAdminAi(token: string | null, onApplied: () => void) {
  const [message, setMessageState] = useState("");
  const [status, setStatus] = useState<Status>("idle");
  const [reply, setReply] = useState("");
  const [actions, setActions] = useState<AiAction[]>([]);
  const [selected, setSelected] = useState<number[]>([]);
  const [results, setResults] = useState<AiApplyResult[]>([]);
  const [error, setError] = useState("");
  const busy = useRef(false);

  const setMessage = (value: string) => setMessageState(value.slice(0, AI_MESSAGE_MAX));

  const ask = useCallback(async () => {
    const text = message.trim();
    if (!token || !text || busy.current) return;
    busy.current = true;
    setStatus("asking");
    setError("");
    try {
      const body = await adminAiPropose(token, text);
      setReply(body.reply);
      setActions(body.actions);
      setSelected(defaultSelected(body.actions));
      setStatus("proposed");
    } catch (e) {
      setError(errorMessage(e));
      setStatus("error");
    } finally {
      busy.current = false;
    }
  }, [token, message]);

  const toggle = useCallback((index: number) => {
    setSelected((prev) => (prev.includes(index) ? prev.filter((i) => i !== index) : [...prev, index]));
  }, []);

  const apply = useCallback(async () => {
    const body = applyBody(actions, selected);
    if (!token || body.actions.length === 0 || busy.current) return;
    busy.current = true;
    setStatus("applying");
    setError("");
    try {
      const done = await adminAiApply(token, body);
      setResults(done.results);
      setStatus("done");
      onApplied(); // 가게 목록을 다시 받습니다
    } catch (e) {
      setError(errorMessage(e));
      setStatus("proposed"); // 안은 그대로 두고 다시 누를 수 있게
    } finally {
      busy.current = false;
    }
  }, [token, actions, selected, onApplied]);

  /** 처음으로 (입력칸도 비움) */
  const reset = useCallback(() => {
    setMessageState("");
    setStatus("idle");
    setReply("");
    setActions([]);
    setSelected([]);
    setResults([]);
    setError("");
  }, []);

  return { message, setMessage, status, reply, actions, selected, results, error, ask, toggle, apply, reset };
}
