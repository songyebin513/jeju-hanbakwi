"use client";

// 구글 로그인 상태를 관리합니다.
// 구글 로그인은 Supabase 가 맡고, "누구인지" 는 우리 서버(GET /me)가 토큰을 확인해 알려 줍니다.
// 그래서 Supabase 세션이 있어도 서버 확인이 실패하면 로그인된 것으로 보지 않습니다.
import { useCallback, useEffect, useState } from "react";
import type { Session } from "@supabase/supabase-js";
import { getMe, type Me } from "@/lib/api";
import { supabase } from "@/lib/supabase";
import { forgetOwnKey } from "@/hooks/useOwnKey";

// disabled: 공개 키가 없음 / checking: 확인 중 / signedOut / signedIn / serverError: 서버가 토큰을 확인하지 못함
export type AuthStatus = "disabled" | "checking" | "signedOut" | "signedIn" | "serverError";

export function useAuth() {
  const [status, setStatus] = useState<AuthStatus>(() => (supabase ? "checking" : "disabled"));
  const [me, setMe] = useState<Me | null>(null);
  // 로그인이 필요한 주소(챗봇 등)에 보낼 토큰. 확인에 성공했을 때만 둡니다.
  const [token, setToken] = useState<string | null>(null);

  // 세션이 바뀔 때마다 서버에 "이 토큰이 누구인지" 물어봅니다.
  const applySession = useCallback(async (session: Session | null) => {
    if (!session) {
      setMe(null);
      setToken(null);
      setStatus("signedOut");
      return;
    }
    try {
      setMe(await getMe(session.access_token));
      setToken(session.access_token);
      setStatus("signedIn");
    } catch {
      // 서버가 꺼져 있거나 토큰을 거절해도 화면은 죽지 않고 "서버 확인 실패" 와 로그아웃 버튼만 보여 줍니다
      setMe(null);
      setToken(null);
      setStatus("serverError");
    }
  }, []);

  useEffect(() => {
    if (!supabase) return;
    const client = supabase;
    void client.auth.getSession().then(({ data }) => applySession(data.session));
    // 구글에서 돌아온 직후 · 로그아웃 · 토큰 갱신 때 불립니다
    const { data } = client.auth.onAuthStateChange((_event, session) => {
      void applySession(session);
    });
    return () => data.subscription.unsubscribe();
  }, [applySession]);

  const signIn = useCallback(async () => {
    if (!supabase) return;
    // 로그인 뒤 지금 보던 주소로 돌아옵니다 (Supabase 의 Redirect URLs 에 이 주소가 있어야 함)
    await supabase.auth.signInWithOAuth({ provider: "google", options: { redirectTo: window.location.href } });
  }, []);

  // 머리띠 · 챗봇 · 관리자 화면의 로그아웃이 모두 여기를 지나므로, 본인 Gemini 키도 여기서 함께 지웁니다.
  const signOut = useCallback(async () => {
    forgetOwnKey();
    if (!supabase) return;
    await supabase.auth.signOut();
  }, []);

  return { status, me, token, signIn, signOut };
}
