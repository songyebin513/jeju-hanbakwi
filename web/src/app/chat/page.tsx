"use client";

// 가게 추천 챗봇 화면: [머리 판(제목 · 설명)] → [대화: 인사 → 예시 질문 → 방문객 말 · 챗봇 답 + 추천 가게 카드] → [입력칸]
// 화면은 조립만 하고, 대화 상태는 hooks/useChat, 서버 호출은 lib/api.ts, 본문 만들기는 lib/chat.ts 가 맡습니다.
// 답을 기다리는 중 · 오류(서버 꺼짐 · DB 오류) · 추천 없음(되묻기) · 간단 추천(rule) 상태를 모두 보여 줍니다.
// 챗봇은 로그인한 사람만 쓰고(무료 3번), 그 뒤에는 본인 Gemini 키(components/chat/OwnKeyPanel)로 묻습니다.
import { useCallback, useEffect, useRef, useState } from "react";
import { AlertCircle, KeyRound, Loader2, LocateFixed, LogIn, LogOut, MapPin, RotateCcw, Send } from "lucide-react";
import { ConsentPanel } from "@/components/chat/ConsentPanel";
import { DeleteAccountPanel } from "@/components/chat/DeleteAccountPanel";
import { OwnKeyPanel } from "@/components/chat/OwnKeyPanel";
import { PlaceCard } from "@/components/place/PlaceCard";
import { PlaceSheet } from "@/components/place/PlaceSheet";
import { useAuth } from "@/hooks/useAuth";
import { useChat } from "@/hooks/useChat";
import { useConsent } from "@/hooks/useConsent";
import { useMyLocation } from "@/hooks/useMyLocation";
import { useOwnKey } from "@/hooks/useOwnKey";
import { AUTH_TEXT, CHAT_TEXT, CONSENT_TEXT } from "@/lib/brand";
import { CHAT_MAX_TEXT, nearLabel, quotaLabel } from "@/lib/chat";
import { chatGate } from "@/lib/consent";
import type { Place } from "@/lib/places";

const BUTTON = "rounded-pill bg-ink px-5 py-2.5 text-sm font-semibold text-sand hover:bg-ink/85 disabled:opacity-60";
const BOT_BUBBLE = "max-w-[46rem] whitespace-pre-line break-keep rounded-card border border-line bg-surface px-4 py-3";

export default function ChatPage() {
  const me = useMyLocation();
  const auth = useAuth();
  const ownKey = useOwnKey();
  const consent = useConsent(auth.status === "signedIn" ? auth.token : null);
  const gate = chatGate(auth.status, consent.status);
  // 로그인했고 동의까지 마쳤을 때만 챗봇을 씁니다. 동의 전에는 토큰을 넘기지 않아 서버를 부르지도 않습니다.
  const signedIn = gate === "ready";
  const chat = useChat(me.location, signedIn ? auth.token : null, ownKey.key);
  const [keyOpen, setKeyOpen] = useState(false);
  const quota = quotaLabel(chat.freeLeft, Boolean(ownKey.key));
  const [input, setInput] = useState("");
  const [opened, setOpened] = useState<Place | null>(null);
  const close = useCallback(() => setOpened(null), []);
  const bottom = useRef<HTMLDivElement>(null);

  // 말이 늘거나 답을 기다리기 시작하면 맨 아래(새 말)로 내립니다.
  useEffect(() => {
    bottom.current?.scrollIntoView({ behavior: "smooth", block: "end" });
  }, [chat.turns.length, chat.sending, chat.error]);

  // 계정을 지운 뒤: 로그아웃합니다. (본인 Gemini 키는 signOut 이 함께 지움)
  const afterDelete = useCallback(async () => {
    await auth.signOut();
  }, [auth]);

  const submit = (text: string) => {
    if (signedIn && chat.send(text)) setInput("");
  };

  return (
    <div className="mx-auto max-w-5xl space-y-6">
      {/* 첫 화면과 같이 판 없이 큰 제목 + 아래 얇은 줄 */}
      <section className="space-y-3 border-b border-line pb-5 pt-2">
        <h1 className="break-keep font-display text-4xl font-medium tracking-[-0.02em] md:text-6xl">{CHAT_TEXT.title}</h1>
        <p className="max-w-2xl break-keep text-muted">{CHAT_TEXT.description}</p>
      </section>

      <section className="space-y-4" aria-live="polite">
        <p className={BOT_BUBBLE}>{CHAT_TEXT.greeting}</p>

        {chat.turns.length === 0 && (
          <div className="flex flex-wrap gap-2">
            {CHAT_TEXT.examples.map((example) => (
              <button
                key={example}
                type="button"
                onClick={() => submit(example)}
                disabled={!signedIn}
                className="rounded-pill border border-line bg-surface px-4 py-2 text-left text-sm hover:bg-tile disabled:opacity-60"
              >
                {example}
              </button>
            ))}
          </div>
        )}

        {chat.turns.map((turn, index) =>
          turn.role === "user" ? (
            <div key={index} className="flex justify-end">
              <p className="max-w-[36rem] whitespace-pre-line break-keep rounded-card bg-ink px-4 py-3 text-sand">{turn.text}</p>
            </div>
          ) : (
            <div key={index} className="space-y-3">
              <div className={BOT_BUBBLE}>
                {turn.mode === "rule" && (
                  <span title={CHAT_TEXT.ruleHint} className="mb-2 inline-block rounded-pill bg-sticker px-2.5 py-0.5 text-xs font-bold text-sticker-ink">
                    {CHAT_TEXT.ruleBadge}
                  </span>
                )}
                {turn.near && (
                  <span
                    title={CHAT_TEXT.distanceNote}
                    className="mb-2 ml-1 inline-flex items-center gap-1 rounded-pill bg-tile px-2.5 py-0.5 text-xs font-bold text-primary"
                  >
                    <MapPin size={12} aria-hidden="true" />
                    {nearLabel(turn.near)}
                  </span>
                )}
                <p>{turn.text}</p>
              </div>
              {turn.places && turn.places.length > 0 && (
                <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-3">
                  {turn.places.map((place) => (
                    <PlaceCard key={place.id} place={place} onOpen={setOpened} />
                  ))}
                </div>
              )}
            </div>
          ),
        )}

        {chat.sending && (
          <p role="status" className="flex items-center gap-2 text-muted">
            <Loader2 className="animate-spin" size={18} aria-hidden="true" />
            {CHAT_TEXT.sending}
          </p>
        )}

        {chat.error && (
          <div role="alert" className="flex flex-wrap items-center gap-3 rounded-card border border-line bg-surface px-4 py-3">
            <AlertCircle className="text-primary" size={20} aria-hidden="true" />
            <p className="min-w-0 flex-1 text-sm">
              <span className="font-bold">{CHAT_TEXT.errorTitle}</span> — {chat.error}
            </p>
            <button type="button" onClick={chat.retry} className={BUTTON}>
              {CHAT_TEXT.resend}
            </button>
          </div>
        )}
        {/* 무료를 다 썼거나 키가 틀렸으면(또는 "내 API 키"를 누르면) 키 칸을 엽니다 */}
        {signedIn && (keyOpen || chat.needKey) && <OwnKeyPanel savedKey={ownKey.key} onSave={ownKey.save} />}

        {/* 아래에 붙은 입력칸이 마지막 말을 가리지 않게, 내려갈 때 입력칸 높이만큼 더 내려갑니다. */}
        <div ref={bottom} className="scroll-mb-28" />
      </section>

      {/* 로그인 직후 동의 안 한 사람: 동의 체크 화면 */}
      {gate === "consent" && <ConsentPanel saving={consent.saving} error={consent.error} onAgree={(marketing) => void consent.agree(marketing)} />}

      {/* 동의 상태를 읽지 못함 */}
      {gate === "consentError" && (
        <div role="alert" className="flex flex-wrap items-center gap-3 rounded-card border border-line bg-surface px-4 py-3">
          <AlertCircle className="text-primary" size={20} aria-hidden="true" />
          <p className="min-w-0 flex-1 text-sm">
            <span className="font-bold">{CONSENT_TEXT.checkFailed}</span> — {consent.error}
          </p>
          <button type="button" onClick={consent.retry} className={BUTTON}>
            {CONSENT_TEXT.retry}
          </button>
        </div>
      )}

      {/* 로그인 전 · 확인 중 · 설정 없음 · 서버 확인 실패: 입력칸 대신 안내 (동의 화면과 동의 확인 실패는 위에서 따로 보여 줌) */}
      {(gate === "login" || gate === "checking" || gate === "authProblem") && (
        <div role="status" className="flex flex-wrap items-center gap-3 rounded-card border border-line bg-surface px-4 py-4">
          {gate === "checking" ? (
            <p className="flex items-center gap-2 text-muted">
              <Loader2 className="animate-spin" size={18} aria-hidden="true" />
              {auth.status === "checking" ? CHAT_TEXT.loginChecking : CONSENT_TEXT.checking}
            </p>
          ) : gate === "login" ? (
            <>
              <div className="min-w-0 flex-1 space-y-1">
                <p className="font-bold">{CHAT_TEXT.loginTitle}</p>
                <p className="break-keep text-sm text-muted">{CHAT_TEXT.loginBody}</p>
              </div>
              <button type="button" onClick={() => void auth.signIn()} className={`inline-flex items-center gap-1.5 ${BUTTON}`}>
                <LogIn size={16} aria-hidden="true" />
                {AUTH_TEXT.signIn}
              </button>
            </>
          ) : (
            <p className="text-sm">{auth.status === "disabled" ? CHAT_TEXT.loginDisabled : CHAT_TEXT.loginServerError}</p>
          )}
        </div>
      )}

      {/* 내 위치 쓰기: 누를 때만 브라우저에 묻고, 켜져 있으면 말을 보낼 때 함께 보냅니다 */}
      <div className="flex flex-wrap items-center gap-2 text-sm">
        <button
          type="button"
          onClick={me.status === "on" ? me.turnOff : me.turnOn}
          disabled={me.status === "asking"}
          aria-pressed={me.status === "on"}
          className={`inline-flex items-center gap-1.5 rounded-pill border px-4 py-2 font-semibold disabled:opacity-60 ${
            me.status === "on" ? "border-primary bg-primary text-sand" : "border-line bg-surface hover:bg-tile"
          }`}
        >
          {me.status === "asking" ? (
            <Loader2 className="animate-spin" size={16} aria-hidden="true" />
          ) : (
            <LocateFixed size={16} aria-hidden="true" />
          )}
          {me.status === "asking" ? CHAT_TEXT.locationAsking : me.status === "on" ? CHAT_TEXT.locationOn : CHAT_TEXT.locationOff}
          {me.status === "on" && <span className="sr-only">({CHAT_TEXT.locationTurnOff})</span>}
        </button>
        {me.status === "error" ? (
          <p role="alert" className="text-xs text-primary">{me.error}</p>
        ) : (
          <p className="text-xs text-muted">{CHAT_TEXT.locationHint}</p>
        )}
        {/* 남은 무료 횟수 · 본인 키 사용 중 + 키 칸 열고 닫기 + 로그아웃 */}
        {signedIn && (
          <div className="ml-auto flex items-center gap-2">
            {quota && <span className="rounded-pill bg-tile px-3 py-1 text-xs font-bold text-primary">{quota}</span>}
            <button
              type="button"
              onClick={() => setKeyOpen((open) => !open)}
              aria-expanded={keyOpen || chat.needKey}
              className="inline-flex items-center gap-1.5 rounded-pill border border-line bg-surface px-3 py-1.5 text-xs font-semibold hover:bg-tile"
            >
              <KeyRound size={14} aria-hidden="true" />
              {CHAT_TEXT.keyButton}
            </button>
            {/* 앱과 같이 키 버튼 옆에 둡니다. 로그아웃하면 본인 Gemini 키도 함께 지워집니다(useAuth.signOut) */}
            <button
              type="button"
              onClick={() => void auth.signOut()}
              className="inline-flex items-center gap-1.5 rounded-pill border border-line bg-surface px-3 py-1.5 text-xs font-semibold hover:bg-tile"
            >
              <LogOut size={14} aria-hidden="true" />
              {AUTH_TEXT.signOut}
            </button>
          </div>
        )}
      </div>

      <form
        onSubmit={(event) => {
          event.preventDefault();
          submit(input);
        }}
        className="sticky bottom-3 flex items-center gap-2 rounded-pill border border-line bg-sand p-2 shadow-md"
      >
        <input
          value={input}
          onChange={(event) => setInput(event.target.value)}
          placeholder={CHAT_TEXT.placeholder}
          aria-label="챗봇에게 보낼 말"
          maxLength={CHAT_MAX_TEXT}
          disabled={!signedIn}
          className="min-w-0 flex-1 bg-transparent px-3 outline-none placeholder:text-muted"
        />
        {chat.turns.length > 0 && (
          <button type="button" onClick={chat.reset} aria-label={CHAT_TEXT.reset} title={CHAT_TEXT.reset} className="p-2 text-muted hover:text-ink">
            <RotateCcw size={18} />
          </button>
        )}
        <button type="submit" disabled={!signedIn || chat.sending || !input.trim()} className={`flex items-center gap-1.5 ${BUTTON}`}>
          <Send size={16} aria-hidden="true" />
          {CHAT_TEXT.send}
        </button>
      </form>

      <p className="text-center text-xs text-muted">{CHAT_TEXT.note}</p>

      {/* 로그인했다면(동의 전이어도) 계정을 지울 수 있어야 합니다 */}
      {auth.status === "signedIn" && <DeleteAccountPanel token={auth.token} onDeleted={afterDelete} />}

      {opened && <PlaceSheet key={opened.id} place={opened} onClose={close} onOpenPlace={setOpened} />}
    </div>
  );
}
