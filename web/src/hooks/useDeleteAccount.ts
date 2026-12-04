"use client";

// 계정 삭제 흐름: 누르기 → 확인 → 지우는 중 → (성공이면 onDeleted) / 오류.
// 서버 호출은 lib/api.ts 의 deleteMe 가 맡습니다. 지운 뒤 로그아웃 · 기기에 둔 키 정리는 부모가 onDeleted 로 합니다.
import { useCallback, useState } from "react";
import { deleteMe, errorMessage } from "@/lib/api";

export type DeleteStep = "idle" | "confirm" | "deleting" | "error";

export function useDeleteAccount(token: string | null, onDeleted: () => void | Promise<void>) {
  const [step, setStep] = useState<DeleteStep>("idle");
  const [error, setError] = useState("");

  const ask = useCallback(() => setStep("confirm"), []);
  const cancel = useCallback(() => {
    setStep("idle");
    setError("");
  }, []);

  const confirm = useCallback(async () => {
    if (!token) return;
    setStep("deleting");
    setError("");
    try {
      await deleteMe(token);
      await onDeleted();
      setStep("idle");
    } catch (e) {
      setError(errorMessage(e));
      setStep("error");
    }
  }, [token, onDeleted]);

  return { step, error, ask, cancel, confirm };
}
