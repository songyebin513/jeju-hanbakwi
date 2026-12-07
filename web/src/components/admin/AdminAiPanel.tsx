"use client";

// 관리자 AI 도우미 칸: [말 입력] → [AI 가 만든 안 목록(체크 · 문제 · 경고)] → [적용] → [결과].
// AI 는 제안만 합니다. 관리자가 체크하고 "적용"을 눌러야 DB 가 바뀝니다. 상태는 hooks/useAdminAi 가 맡습니다.
import { AlertCircle, CheckCircle2, Loader2, Sparkles, XCircle } from "lucide-react";
import { useAdminAi } from "@/hooks/useAdminAi";
import { AI_MESSAGE_MAX, applyBody, opLabel, resultSummary } from "@/lib/adminAi";
import { ADMIN_AI_TEXT as T } from "@/lib/brand";

const BUTTON = "rounded-pill bg-ink px-5 py-2.5 text-sm font-semibold text-sand hover:bg-ink/85 disabled:opacity-60";
const SMALL = "inline-flex items-center gap-1 rounded-pill border border-line px-3 py-1 text-xs font-semibold hover:bg-tile disabled:opacity-60";

const FIELD_LABELS: Record<string, string> = {
  name: "이름",
  category: "종류",
  area: "지역",
  address: "주소",
  kakao_category: "카카오 분류",
  one_liner: "한 줄 소개",
  item_name: "물품",
  item_price: "가격",
  item_new_name: "새 물품 이름",
};

export function AdminAiPanel({ token, onApplied }: { token: string; onApplied: () => void }) {
  const ai = useAdminAi(token, onApplied);
  const working = ai.status === "asking" || ai.status === "applying";
  const selectedCount = applyBody(ai.actions, ai.selected).actions.length;

  return (
    <section aria-label={T.title} className="space-y-3 rounded-card border border-line bg-surface p-4">
      <h2 className="flex items-center gap-2 font-display text-xl font-medium">
        <Sparkles size={18} aria-hidden />
        {T.title}
      </h2>
      <p className="break-keep text-sm text-muted">{T.description}</p>

      {(ai.status === "idle" || ai.status === "asking" || ai.status === "error") && (
        <form
          onSubmit={(e) => {
            e.preventDefault();
            void ai.ask();
          }}
          className="space-y-2"
        >
          <textarea
            value={ai.message}
            onChange={(e) => ai.setMessage(e.target.value)}
            placeholder={T.placeholder}
            aria-label={T.title}
            rows={3}
            maxLength={AI_MESSAGE_MAX}
            disabled={working}
            className="w-full rounded-card border border-line bg-sand p-3 text-sm focus-visible:outline-2 focus-visible:outline-secondary"
          />
          <button type="submit" disabled={working || !ai.message.trim()} className={BUTTON}>
            {ai.status === "asking" ? T.asking : ai.status === "error" ? T.retry : T.ask}
          </button>
        </form>
      )}

      {ai.status === "asking" && (
        <p role="status" className="flex items-center gap-2 text-muted">
          <Loader2 size={16} className="animate-spin" aria-hidden />
          {T.asking}
        </p>
      )}

      {ai.status === "error" && (
        <div role="alert" className="space-y-1 text-sm">
          <p className="flex items-center gap-2 font-semibold">
            <AlertCircle size={16} aria-hidden />
            {T.failedTitle}
          </p>
          <p className="text-muted">{ai.error}</p>
        </div>
      )}

      {(ai.status === "proposed" || ai.status === "applying") && (
        <div className="space-y-3">
          {ai.reply && <p className="break-keep rounded-card bg-tile px-3 py-2 text-sm">{ai.reply}</p>}
          {ai.actions.length === 0 ? (
            <p className="text-sm text-muted">{T.noActions}</p>
          ) : (
            <>
              <h3 className="text-sm font-semibold">{T.proposalTitle}</h3>
              <ul className="divide-y divide-line rounded-card border border-line">
                {ai.actions.map((action, i) => (
                  <li key={i} className="flex gap-3 px-3 py-2">
                    <input
                      type="checkbox"
                      checked={ai.selected.includes(i) && !action.problem}
                      disabled={!!action.problem || working}
                      onChange={() => ai.toggle(i)}
                      aria-label={`${opLabel(action.op)} ${action.place_name ?? ""}`}
                      className="mt-1"
                    />
                    <div className="min-w-0 flex-1 text-sm">
                      <p className="break-keep font-semibold">
                        <span className="mr-2 rounded-pill bg-ink px-2 py-0.5 align-middle text-xs text-sand">{opLabel(action.op)}</span>
                        {action.place_name}
                      </p>
                      {action.summary && <p className="break-keep text-muted">{action.summary}</p>}
                      {action.fields && (
                        <dl className="mt-1 grid grid-cols-[auto_1fr] gap-x-2 text-xs text-muted">
                          {Object.entries(action.fields).map(([key, value]) =>
                            value ? (
                              <div key={key} className="contents">
                                <dt>{FIELD_LABELS[key] ?? key}</dt>
                                <dd className="break-keep text-ink">{String(value)}</dd>
                              </div>
                            ) : null,
                          )}
                        </dl>
                      )}
                      {action.problem && (
                        <p role="alert" className="mt-1 break-keep text-xs text-primary">
                          <b>{T.problemLabel}</b> · {action.problem}
                        </p>
                      )}
                      {action.warning && (
                        <p className="mt-1 break-keep text-xs text-secondary">
                          <b>{T.warningLabel}</b> · {action.warning}
                        </p>
                      )}
                    </div>
                  </li>
                ))}
              </ul>
              {ai.actions.some((a) => a.op === "create") && <p className="text-xs text-muted">{T.noCoords}</p>}
            </>
          )}
          {ai.error && (
            <p role="alert" className="text-sm text-primary">
              {ai.error}
            </p>
          )}
          <div className="flex flex-wrap items-center gap-2">
            {ai.actions.length > 0 && (
              <button type="button" onClick={() => void ai.apply()} disabled={working || selectedCount === 0} className={BUTTON}>
                {ai.status === "applying" ? T.applying : T.apply(selectedCount)}
              </button>
            )}
            <button type="button" onClick={ai.reset} disabled={working} className={SMALL}>
              {T.newAsk}
            </button>
            {ai.actions.length > 0 && selectedCount === 0 && <span className="text-xs text-muted">{T.nothingSelected}</span>}
          </div>
        </div>
      )}

      {ai.status === "done" && (
        <div className="space-y-3" role="status">
          <h3 className="text-sm font-semibold">
            {T.resultTitle} · {resultSummary(ai.results)}
          </h3>
          <ul className="space-y-1 text-sm">
            {ai.results.map((r, i) => (
              <li key={i} className="flex items-start gap-2">
                {r.ok ? (
                  <CheckCircle2 size={16} className="mt-0.5 shrink-0" aria-hidden />
                ) : (
                  <XCircle size={16} className="mt-0.5 shrink-0 text-primary" aria-hidden />
                )}
                <span className="break-keep">
                  {opLabel(r.op)} · {r.ok ? T.okLabel : `${T.failLabel}: ${r.error}`}
                </span>
              </li>
            ))}
          </ul>
          <button type="button" onClick={ai.reset} className={BUTTON}>
            {T.newAsk}
          </button>
        </div>
      )}
    </section>
  );
}
