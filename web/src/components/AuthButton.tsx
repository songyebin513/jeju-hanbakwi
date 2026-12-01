"use client";

// 머리띠 오른쪽의 구글 로그인 버튼. 상태는 hooks/useAuth.ts 가 갖고, 여기서는 보여 주기만 합니다.
import { Loader2, LogIn, LogOut } from "lucide-react";
import { useAuth } from "@/hooks/useAuth";
import { displayName } from "@/lib/auth";
import { AUTH_TEXT } from "@/lib/brand";

// 짙은 머리띠 위의 테두리 알약 버튼
const PILL =
  "inline-flex items-center gap-1.5 rounded-pill border border-sand/40 px-3 py-1 text-sm font-semibold text-sand transition hover:bg-sand/10 focus-visible:outline-2 focus-visible:outline-sand";

export function AuthButton() {
  const { status, me, signIn, signOut } = useAuth();

  if (status === "disabled") {
    // 공개 키가 없을 때: 버튼 대신 작은 안내 (마우스를 올리면 설정 방법)
    return (
      <span className="text-xs text-sand/60" title={AUTH_TEXT.notConfiguredHint}>
        {AUTH_TEXT.notConfigured}
      </span>
    );
  }

  if (status === "checking") {
    return (
      <span className="inline-flex items-center gap-1.5 text-sm text-sand/75" role="status">
        <Loader2 size={14} className="animate-spin" aria-hidden />
        {AUTH_TEXT.checking}
      </span>
    );
  }

  if (status === "signedOut") {
    return (
      <button type="button" onClick={() => void signIn()} className={PILL}>
        <LogIn size={14} aria-hidden />
        {AUTH_TEXT.signIn}
      </button>
    );
  }

  // 로그인됨 또는 서버 확인 실패: 둘 다 로그아웃은 할 수 있어야 합니다
  return (
    <div className="flex items-center gap-2">
      <span className="text-sm text-sand/85">
        {status === "signedIn" ? displayName(me?.email) : AUTH_TEXT.serverCheckFailed}
      </span>
      <button type="button" onClick={() => void signOut()} className={PILL}>
        <LogOut size={14} aria-hidden />
        {AUTH_TEXT.signOut}
      </button>
    </div>
  );
}
