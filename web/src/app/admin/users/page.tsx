"use client";

// 관리자 사용자 관리 화면: [메뉴 · 제목] → [이메일 검색 · 정지된 사용자만] → [사용자 표(이용 정지 · 해제)] → [쪽 넘기기]
// 사용자는 지우지 않고 이용 정지/해제만 합니다. 관리자인지는 서버가 정합니다(ADMIN_EMAILS).
// 로그인 전 · 관리자 아님 · 서버 오류 · 빈 목록 상태를 모두 보여 줍니다. 상태는 hooks/useAdminUsers, 서버 호출은 lib/api.ts.
import { useState } from "react";
import { AlertCircle, Ban, CircleCheck, Loader2, LogIn, LogOut, Search } from "lucide-react";
import { AdminNav } from "@/components/admin/AdminNav";
import { useAdminUsers } from "@/hooks/useAdminUsers";
import { useAuth } from "@/hooks/useAuth";
import { shortDate, type AdminUser } from "@/lib/admin";
import { errorMessage } from "@/lib/api";
import { displayName } from "@/lib/auth";
import { ADMIN_TEXT, ADMIN_USER_TEXT as T, AUTH_TEXT } from "@/lib/brand";

const BUTTON = "rounded-pill bg-ink px-5 py-2.5 text-sm font-semibold text-sand hover:bg-ink/85 disabled:opacity-60";
const SMALL = "inline-flex items-center gap-1 rounded-pill border border-line px-3 py-1 text-xs font-semibold hover:bg-tile disabled:opacity-60";

export default function AdminUsersPage() {
  const auth = useAuth();
  const admin = useAdminUsers(auth.status === "signedIn" ? auth.token : null);
  const [busyId, setBusyId] = useState<string | null>(null);
  const [actionError, setActionError] = useState("");
  const [suspending, setSuspending] = useState<AdminUser | null>(null); // 정지 사유를 묻는 창
  const [reason, setReason] = useState("");

  const run = async (user: AdminUser, suspended: boolean, why = "") => {
    setBusyId(user.id);
    setActionError("");
    try {
      await admin.setSuspended(user.id, suspended, why);
      setSuspending(null);
    } catch (e) {
      setActionError(errorMessage(e)); // 예: 자기 자신 · 관리자는 정지할 수 없어요 (409)
      setSuspending(null);
    } finally {
      setBusyId(null);
    }
  };

  const head = (
    <section className="space-y-3 border-b border-line pb-5 pt-2">
      <AdminNav current="users" />
      <h1 className="break-keep font-display text-4xl font-medium tracking-[-0.02em] md:text-6xl">{T.title}</h1>
      <p className="max-w-2xl break-keep text-muted">{T.description}</p>
      {auth.status === "signedIn" && (
        <p className="flex flex-wrap items-center gap-2 text-sm text-muted">
          <span>{displayName(auth.me?.email)}</span>
          <button type="button" onClick={() => void auth.signOut()} className={SMALL}>
            <LogOut size={12} aria-hidden />
            {AUTH_TEXT.signOut}
          </button>
        </p>
      )}
    </section>
  );

  if (auth.status !== "signedIn") {
    return (
      <div className="space-y-6">
        {head}
        {auth.status === "signedOut" ? (
          <button type="button" onClick={() => void auth.signIn()} className={`${BUTTON} inline-flex items-center gap-1.5`}>
            <LogIn size={16} aria-hidden />
            {AUTH_TEXT.signIn}
          </button>
        ) : (
          <p role="status" className="text-muted">
            {auth.status === "checking" ? AUTH_TEXT.checking : auth.status === "disabled" ? AUTH_TEXT.notConfigured : AUTH_TEXT.serverCheckFailed}
          </p>
        )}
      </div>
    );
  }

  if (admin.status === "forbidden") {
    return (
      <div className="space-y-6">
        {head}
        <p role="alert" className="rounded-card border border-line bg-surface px-4 py-3">{ADMIN_TEXT.forbidden}</p>
      </div>
    );
  }

  return (
    <div className="space-y-6">
      {head}

      <section className="flex flex-wrap items-center gap-3">
        <label className="relative block min-w-56 flex-1">
          <Search size={16} className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-muted" aria-hidden />
          <input
            type="search"
            value={admin.q}
            onChange={(e) => admin.setQ(e.target.value)}
            placeholder={T.searchPlaceholder}
            aria-label={T.searchPlaceholder}
            className="w-full rounded-pill border border-line bg-surface py-2.5 pl-9 pr-4 text-sm focus-visible:outline-2 focus-visible:outline-secondary"
          />
        </label>
        <label className="inline-flex items-center gap-2 text-sm font-medium">
          <input type="checkbox" checked={admin.suspendedOnly} onChange={(e) => admin.setSuspendedOnly(e.target.checked)} />
          {T.suspendedOnly}
        </label>
      </section>

      {admin.status === "loading" && admin.items.length === 0 && (
        <p role="status" className="flex items-center gap-2 text-muted">
          <Loader2 size={16} className="animate-spin" aria-hidden />
          {ADMIN_TEXT.loading}
        </p>
      )}

      {admin.status === "error" && (
        <div role="alert" className="space-y-2 rounded-card border border-line bg-surface p-4">
          <p className="flex items-center gap-2 font-semibold">
            <AlertCircle size={16} aria-hidden />
            {T.title}
          </p>
          <p className="text-sm text-muted">{admin.error}</p>
          <button type="button" onClick={() => void admin.retry()} className={BUTTON}>
            {ADMIN_TEXT.retry}
          </button>
        </div>
      )}

      {admin.status === "ready" && (
        <section className="space-y-3">
          <p className="text-sm text-muted">{T.count(admin.total)}</p>
          {actionError && (
            <p role="alert" className="text-sm text-primary">
              <b>{T.failed}</b> · {actionError}
            </p>
          )}
          {admin.items.length === 0 ? (
            <p className="rounded-card border border-line bg-surface px-4 py-6 text-center text-muted">{T.empty}</p>
          ) : (
            <ul className="divide-y divide-line rounded-card border border-line bg-surface">
              {admin.items.map((user) => (
                <li key={user.id} className={`flex flex-wrap items-center gap-3 px-4 py-3 ${user.suspended ? "bg-tile/50" : ""}`}>
                  <div className="min-w-0 flex-1">
                    <p className="break-all font-semibold">
                      {user.email ?? user.id}
                      {user.suspended && <span className="ml-2 rounded-pill bg-ink px-2 py-0.5 align-middle text-xs font-semibold text-sand">{T.suspendedBadge}</span>}
                    </p>
                    <p className="text-xs text-muted">
                      {T.joined} {shortDate(user.created_at)} · {T.lastSignIn} {shortDate(user.last_sign_in_at)}
                      {user.suspended && user.reason && ` · ${T.reasonShown(user.reason)}`}
                    </p>
                  </div>
                  {user.suspended ? (
                    <button type="button" onClick={() => void run(user, false)} disabled={busyId === user.id} className={SMALL}>
                      <CircleCheck size={12} aria-hidden />
                      {busyId === user.id ? T.working : T.unsuspend}
                    </button>
                  ) : (
                    <button
                      type="button"
                      onClick={() => {
                        setSuspending(user);
                        setReason("");
                        setActionError("");
                      }}
                      disabled={busyId === user.id}
                      className={SMALL}
                    >
                      <Ban size={12} aria-hidden />
                      {T.suspend}
                    </button>
                  )}
                </li>
              ))}
            </ul>
          )}

          {admin.pages > 1 && (
            <nav className="flex items-center justify-center gap-3" aria-label="쪽">
              <button type="button" className={SMALL} disabled={admin.page <= 1} onClick={() => admin.setPage(admin.page - 1)}>
                {ADMIN_TEXT.prev}
              </button>
              <span className="text-sm text-muted">{ADMIN_TEXT.pageOf(admin.page, admin.pages)}</span>
              <button type="button" className={SMALL} disabled={admin.page >= admin.pages} onClick={() => admin.setPage(admin.page + 1)}>
                {ADMIN_TEXT.next}
              </button>
            </nav>
          )}
        </section>
      )}

      {suspending && (
        <div role="alertdialog" aria-modal="true" aria-label={T.dialogTitle(suspending.email ?? suspending.id)} className="fixed inset-0 z-50 flex items-center justify-center bg-ink/40 p-4">
          <div className="w-full max-w-sm space-y-3 rounded-card border border-line bg-sand p-5">
            <h2 className="break-all font-display text-xl font-medium">{T.dialogTitle(suspending.email ?? suspending.id)}</h2>
            <p className="text-sm text-muted">{T.dialogBody}</p>
            <label className="block space-y-1 text-sm">
              <span className="font-medium text-muted">{T.reasonLabel}</span>
              <textarea
                value={reason}
                maxLength={200}
                rows={3}
                onChange={(e) => setReason(e.target.value)}
                className="w-full rounded-card border border-line bg-surface px-3 py-2 text-sm focus-visible:outline-2 focus-visible:outline-secondary"
              />
            </label>
            <div className="flex gap-2">
              <button type="button" onClick={() => void run(suspending, true, reason)} disabled={busyId === suspending.id} className={BUTTON}>
                {busyId === suspending.id ? T.working : T.confirm}
              </button>
              <button type="button" onClick={() => setSuspending(null)} disabled={busyId === suspending.id} className="rounded-pill border border-line px-5 py-2 text-sm font-semibold hover:bg-tile disabled:opacity-60">
                {T.cancel}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
