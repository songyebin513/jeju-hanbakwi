"use client";

// 챗봇의 "내 Gemini API 키" 칸. 무료 3번을 다 쓰면 열리고, 머리 쪽 "내 API 키" 버튼으로도 엽니다.
// 키는 hooks/useOwnKey 가 이 브라우저에만 둡니다. 여기서는 입력 · 저장 · 지우기만 보여 줍니다.
import { useState } from "react";
import { ExternalLink, KeyRound } from "lucide-react";
import { CHAT_TEXT } from "@/lib/brand";
import { OWN_KEY_MAX, cleanKey, maskKey } from "@/lib/chat";

type Props = { savedKey: string; onSave: (key: string) => void };

export function OwnKeyPanel({ savedKey, onSave }: Props) {
  const [input, setInput] = useState("");
  const [invalid, setInvalid] = useState(false);

  const save = () => {
    const key = cleanKey(input);
    setInvalid(!key);
    if (!key) return;
    onSave(key);
    setInput("");
  };

  return (
    <section aria-label={CHAT_TEXT.keyTitle} className="space-y-3 rounded-card border border-line bg-surface p-4">
      <h2 className="flex items-center gap-2 font-bold">
        <KeyRound size={18} className="text-primary" aria-hidden="true" />
        {CHAT_TEXT.keyTitle}
      </h2>
      <p className="break-keep text-sm text-muted">{CHAT_TEXT.keyBody}</p>
      <a
        href={CHAT_TEXT.keyGetUrl}
        target="_blank"
        rel="noopener noreferrer"
        className="inline-flex items-center gap-1 text-sm font-semibold text-primary underline underline-offset-2"
      >
        {CHAT_TEXT.keyGetLink}
        <ExternalLink size={14} aria-hidden="true" />
      </a>

      {savedKey ? (
        <div className="flex flex-wrap items-center gap-3 text-sm">
          <span>
            {CHAT_TEXT.keySaved}: <code className="rounded bg-tile px-1.5 py-0.5">{maskKey(savedKey)}</code>
          </span>
          <button type="button" onClick={() => onSave("")} className="rounded-pill border border-line px-4 py-1.5 font-semibold hover:bg-tile">
            {CHAT_TEXT.keyRemove}
          </button>
          <span className="text-xs text-muted">{CHAT_TEXT.keyShared}</span>
        </div>
      ) : (
        <form
          onSubmit={(event) => {
            event.preventDefault();
            save();
          }}
          className="flex flex-wrap gap-2"
        >
          {/* password 칸: 옆 사람이 화면으로 키를 읽지 못하게 가립니다 */}
          <input
            type="password"
            value={input}
            onChange={(event) => setInput(event.target.value)}
            placeholder={CHAT_TEXT.keyPlaceholder}
            aria-label={CHAT_TEXT.keyTitle}
            maxLength={OWN_KEY_MAX + 20}
            autoComplete="off"
            className="min-w-0 flex-1 rounded-pill border border-line bg-sand px-4 py-2 text-sm outline-none focus-visible:border-primary"
          />
          <button
            type="submit"
            disabled={!input.trim()}
            className="rounded-pill bg-primary px-5 py-2 text-sm font-semibold text-sand hover:bg-primary-dark disabled:opacity-60"
          >
            {CHAT_TEXT.keySave}
          </button>
          {invalid && (
            <p role="alert" className="w-full text-xs text-primary">
              {CHAT_TEXT.keyInvalid}
            </p>
          )}
        </form>
      )}
    </section>
  );
}
