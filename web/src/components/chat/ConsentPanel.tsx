"use client";

// 로그인 직후 동의 안 한 사람에게 보여 주는 동의 체크 화면. 필수는 모두 체크해야 "동의하고 시작하기"가 켜집니다.
// 저장은 부모가 준 onAgree(선택 동의 여부)가 합니다. 동의하지 않으면 챗봇만 막히고 가게 둘러보기는 그대로입니다.
import { useState } from "react";
import Link from "next/link";
import { AlertCircle, Loader2 } from "lucide-react";
import { CONSENT_TEXT } from "@/lib/brand";
import { canAgree } from "@/lib/consent";
import { CONSENT_ITEMS, LEGAL_NOTICE } from "@/lib/legal";

const BUTTON = "rounded-pill bg-ink px-5 py-2.5 text-sm font-semibold text-sand hover:bg-ink/85 disabled:opacity-60";

type Props = { saving: boolean; error: string; onAgree: (marketing: boolean) => void };

export function ConsentPanel({ saving, error, onAgree }: Props) {
  const [checked, setChecked] = useState<Record<string, boolean>>({});
  const [declined, setDeclined] = useState(false);
  const allowed = canAgree(CONSENT_ITEMS, checked);

  return (
    <section aria-labelledby="consent-title" className="space-y-4 rounded-card border border-line bg-surface px-5 py-5">
      <p role="note" className="text-xs font-bold text-muted">{LEGAL_NOTICE}</p>
      <div className="space-y-1">
        <h2 id="consent-title" className="text-lg font-bold">{CONSENT_TEXT.title}</h2>
        <p className="break-keep text-sm text-muted">{CONSENT_TEXT.body}</p>
      </div>

      <ul className="space-y-3">
        {CONSENT_ITEMS.map((item) => (
          <li key={item.id} className="rounded-card border border-line bg-sand px-4 py-3">
            <label className="flex cursor-pointer items-start gap-3">
              <input
                type="checkbox"
                checked={checked[item.id] === true}
                onChange={(event) => setChecked((prev) => ({ ...prev, [item.id]: event.target.checked }))}
                disabled={saving}
                className="mt-1 h-4 w-4 shrink-0 accent-primary"
              />
              <span className="min-w-0 space-y-1">
                <span className="block text-sm font-bold">
                  <span className={`mr-1.5 rounded-pill px-2 py-0.5 text-xs ${item.required ? "bg-primary text-sand" : "bg-tile text-primary"}`}>
                    {item.required ? CONSENT_TEXT.requiredTag : CONSENT_TEXT.optionalTag}
                  </span>
                  {item.title}
                </span>
                {item.summary.map((line) => (
                  <span key={line} className="block break-keep text-xs text-muted">{line}</span>
                ))}
              </span>
            </label>
          </li>
        ))}
      </ul>

      <p className="text-xs">
        <Link href="/privacy" target="_blank" className="font-semibold underline">{CONSENT_TEXT.policyLink} {CONSENT_TEXT.readMore}</Link>
        {" · "}
        <Link href="/consent" target="_blank" className="font-semibold underline">{CONSENT_TEXT.consentLink} {CONSENT_TEXT.readMore}</Link>
      </p>

      {error && (
        <p role="alert" className="flex items-center gap-2 text-sm">
          <AlertCircle className="shrink-0 text-primary" size={18} aria-hidden="true" />
          <span><span className="font-bold">{CONSENT_TEXT.saveFailed}</span> — {error}</span>
        </p>
      )}
      {declined && <p role="status" className="break-keep text-sm">{CONSENT_TEXT.declined}</p>}

      <div className="flex flex-wrap items-center gap-3">
        <button type="button" disabled={!allowed || saving} onClick={() => onAgree(checked.marketing === true)} className={`inline-flex items-center gap-1.5 ${BUTTON}`}>
          {saving && <Loader2 className="animate-spin" size={16} aria-hidden="true" />}
          {saving ? CONSENT_TEXT.agreeing : CONSENT_TEXT.agree}
        </button>
        {/* 동의하지 않음: 저장하지 않고 챗봇만 막힌 채로 둡니다. 가게 둘러보기로 가는 길을 함께 보여 줍니다. */}
        <button type="button" onClick={() => setDeclined(true)} disabled={saving} className="rounded-pill border border-line px-5 py-2.5 text-sm font-semibold hover:bg-tile disabled:opacity-60">
          {CONSENT_TEXT.decline}
        </button>
        {declined && <Link href="/" className="text-sm font-semibold underline">{CONSENT_TEXT.backHome}</Link>}
      </div>
      {!allowed && <p className="text-xs text-muted">{CONSENT_TEXT.needRequired}</p>}
    </section>
  );
}
