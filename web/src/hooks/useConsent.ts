"use client";

// 개인정보 동의 상태: 로그인한 사람이 지금 문서 버전에 동의했는지 묻고, 동의를 저장합니다.
// 서버 호출은 lib/api.ts, 어떤 화면을 보여 줄지는 lib/consent.ts 가 맡습니다.
import { useCallback, useEffect, useState } from "react";
import { errorMessage, getConsent, putConsent } from "@/lib/api";
import type { ConsentStatus } from "@/lib/consent";
import { LEGAL_VERSION } from "@/lib/legal";

/** token: 로그인 토큰(없으면 묻지 않음) */
export function useConsent(token: string | null) {
  const [status, setStatus] = useState<ConsentStatus>("idle");
  const [error, setError] = useState("");
  const [saving, setSaving] = useState(false);
  // 다시 시도 버튼이 불러오기를 다시 돌리게 하는 숫자
  const [attempt, setAttempt] = useState(0);

  useEffect(() => {
    if (!token) return;
    let alive = true;
    // 비동기 작업의 시작을 알리는 상태 갱신입니다. 로그인 토큰이 바뀔 때마다 새로 묻습니다.
    // eslint-disable-next-line react-hooks/set-state-in-effect
    setStatus("loading");
    setError("");
    getConsent(token)
      .then((consent) => alive && setStatus(consent.agreed ? "agreed" : "needed"))
      .catch((e) => {
        if (!alive) return;
        setError(errorMessage(e));
        setStatus("error");
      });
    return () => {
      alive = false;
    };
  }, [token, attempt]);

  // 로그아웃하면 상태를 처음으로 돌립니다. (다음 사람에게 이전 동의 상태가 남지 않게)
  const signedOut = !token;
  useEffect(() => {
    if (signedOut) {
      // eslint-disable-next-line react-hooks/set-state-in-effect
      setStatus("idle");
    }
  }, [signedOut]);

  const agree = useCallback(
    async (marketing: boolean) => {
      if (!token) return;
      setSaving(true);
      setError("");
      try {
        const consent = await putConsent(token, LEGAL_VERSION, marketing);
        setStatus(consent.agreed ? "agreed" : "needed");
      } catch (e) {
        setError(errorMessage(e));
      } finally {
        setSaving(false);
      }
    },
    [token],
  );

  const retry = useCallback(() => setAttempt((n) => n + 1), []);

  return { status, error, saving, agree, retry };
}
