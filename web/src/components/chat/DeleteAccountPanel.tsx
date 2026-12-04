"use client";

// 로그인한 사람이 "계정 삭제"를 누르면 한 번 더 묻고 지웁니다. (스토어 필수 조건)
// 챗봇 화면 맨 아래에 두어, 동의 전에도 · 동의를 거절한 뒤에도 로그인했다면 항상 보입니다.
import { AlertCircle, Loader2 } from "lucide-react";
import { useDeleteAccount } from "@/hooks/useDeleteAccount";
import { DELETE_TEXT } from "@/lib/brand";

type Props = { token: string | null; onDeleted: () => void | Promise<void> };

export function DeleteAccountPanel({ token, onDeleted }: Props) {
  const del = useDeleteAccount(token, onDeleted);

  if (del.step === "idle") {
    return (
      <p className="text-center text-xs">
        <button type="button" onClick={del.ask} className="text-muted underline hover:text-ink">
          {DELETE_TEXT.button}
        </button>
      </p>
    );
  }

  return (
    <section role="alertdialog" aria-labelledby="delete-title" className="space-y-3 rounded-card border border-primary bg-surface px-5 py-4">
      <h2 id="delete-title" className="font-bold">{DELETE_TEXT.title}</h2>
      <p className="break-keep text-sm">{DELETE_TEXT.body}</p>
      {del.step === "error" && (
        <p role="alert" className="flex items-center gap-2 text-sm">
          <AlertCircle className="shrink-0 text-primary" size={18} aria-hidden="true" />
          <span><span className="font-bold">{DELETE_TEXT.failed}</span> — {del.error}</span>
        </p>
      )}
      <div className="flex flex-wrap gap-3">
        <button
          type="button"
          onClick={() => void del.confirm()}
          disabled={del.step === "deleting"}
          className="inline-flex items-center gap-1.5 rounded-pill bg-primary px-5 py-2.5 text-sm font-semibold text-sand disabled:opacity-60"
        >
          {del.step === "deleting" && <Loader2 className="animate-spin" size={16} aria-hidden="true" />}
          {del.step === "deleting" ? DELETE_TEXT.deleting : DELETE_TEXT.confirm}
        </button>
        <button type="button" onClick={del.cancel} disabled={del.step === "deleting"} className="rounded-pill border border-line px-5 py-2.5 text-sm font-semibold hover:bg-tile disabled:opacity-60">
          {DELETE_TEXT.cancel}
        </button>
      </div>
    </section>
  );
}
