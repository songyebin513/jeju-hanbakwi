"use client";

// 첫 화면 = 실제 가게 목록: [머리 판(제목 · 출처 · 검색)] → [종류 칩] [지역 칩] → [지역 지도] → [개수] → [가게 카드 격자] → [더 보기] → (누르면) 옆 시트
// 화면은 조립만 하고, 상태·불러오기는 hooks/usePlaces, 서버 호출은 lib/api.ts, 계산은 lib/places.ts 가 맡습니다.
// 불러오는 중 · 오류(서버 꺼짐) · 결과 없음 · 더 불러오기 실패 상태를 모두 보여 줍니다.
import { useCallback, useState } from "react";
import { AlertCircle, Loader2, Search, X } from "lucide-react";
import { PlaceCard } from "@/components/place/PlaceCard";
import { PlaceAreaMap } from "@/components/place/PlaceAreaMap";
import { PlaceChips } from "@/components/place/PlaceChips";
import { PlaceSheet } from "@/components/place/PlaceSheet";
import { usePlaces } from "@/hooks/usePlaces";
import { PLACE_TEXT } from "@/lib/brand";
import { PLACE_AREAS, PLACE_CATEGORIES, type Place } from "@/lib/places";

const BUTTON = "rounded-pill bg-ink px-5 py-2.5 text-sm font-semibold text-sand hover:bg-ink/85 disabled:opacity-60";

export default function HomePage() {
  const place = usePlaces();
  // 카드를 누르면 그 가게를 시트로 엽니다. 닫기 함수는 시트의 Esc 처리(useEffect)가 매번 다시 걸리지 않게 고정합니다.
  const [opened, setOpened] = useState<Place | null>(null);
  const close = useCallback(() => setOpened(null), []);

  return (
    <div className="space-y-8">
      {/* 머리: 큰 오라 그림(글자 없는 장식) → 작은 대문자 출처 → 아주 큰 좁은 대문자 제목(마지막 단어만 기울인 세리프) → 줄 하나로 나눈 소개 | 검색 */}
      <section>
        <div aria-hidden="true" className="aura-hero h-64 md:h-[26rem]" />
        <p className="mt-3 font-display text-sm uppercase">{PLACE_TEXT.sourceBadge}</p>
        <h1 className="mt-1 break-keep font-display text-5xl uppercase leading-[0.92] tracking-[-0.02em] text-primary md:text-8xl">
          {PLACE_TEXT.title.split(" ").slice(0, -1).join(" ")}{" "}
          <span className="font-serif normal-case italic">{PLACE_TEXT.title.split(" ").slice(-1)}</span>
        </h1>

        {/* 칸 안의 긴 줄이 칸을 밀어 화면 밖으로 넘치지 않게 [&>*]:min-w-0 */}
        <div className="mt-6 grid gap-4 border-b border-line pb-5 md:grid-cols-3 [&>*]:min-w-0">
          <p className="break-keep text-sm text-muted">{PLACE_TEXT.description}</p>

          <label className="flex h-11 items-center gap-3 border-b border-ink text-ink md:col-span-2">
          <Search size={20} className="text-muted" aria-hidden="true" />
          <input
            type="search"
            value={place.q}
            onChange={(event) => place.setQ(event.target.value)}
            placeholder={PLACE_TEXT.searchPlaceholder}
            aria-label="가게 이름 검색"
            maxLength={50}
            className="min-w-0 flex-1 bg-transparent outline-none placeholder:text-muted [&::-webkit-search-cancel-button]:hidden"
          />
          {place.q && (
            <button type="button" onClick={() => place.setQ("")} aria-label="검색어 지우기" className="text-muted hover:text-ink">
              <X size={18} />
            </button>
          )}
          </label>
        </div>
      </section>

      {/* 칩: 판 없이 종류 | 지역 두 칸, 아래 얇은 줄 */}
      <section className="grid gap-5 border-b border-line pb-5 md:grid-cols-[1fr_2fr] [&>*]:min-w-0">
        <div>
          <PlaceChips label={PLACE_TEXT.categoryLabel} options={PLACE_CATEGORIES} value={place.category} onChange={place.setCategory} />
        </div>
        <div>
          <PlaceChips label={PLACE_TEXT.areaLabel} options={PLACE_AREAS} value={place.area} onChange={place.setArea} />
        </div>
      </section>

      {/* 지역 아래 지도(개략도): 지역마다 가게 수, 누르면 지역 칩과 같이 그 지역으로 거릅니다 */}
      <PlaceAreaMap category={place.category} q={place.searchQ} area={place.area} onSelect={place.setArea} />

      <section className="space-y-4" aria-live="polite">
        {place.status === "loading" ? (
          <p role="status" className="flex items-center justify-center gap-2 py-16 text-muted">
            <Loader2 className="animate-spin" size={20} aria-hidden="true" />
            {PLACE_TEXT.loading}
          </p>
        ) : place.status === "error" ? (
          <div role="alert" className="rounded-hero border border-line bg-surface px-6 py-14 text-center">
            <AlertCircle className="mx-auto text-primary" size={32} aria-hidden="true" />
            <p className="mt-2 font-bold">{PLACE_TEXT.errorTitle}</p>
            <p className="mt-1 text-sm text-muted">{place.error}</p>
            <button type="button" onClick={place.retry} className={`mt-4 ${BUTTON}`}>
              {PLACE_TEXT.retry}
            </button>
          </div>
        ) : place.items.length === 0 ? (
          <div className="rounded-hero border border-dashed border-line bg-surface px-6 py-14 text-center">
            <p className="font-bold">{PLACE_TEXT.emptyTitle}</p>
            <p className="mt-1 text-sm text-muted">{PLACE_TEXT.emptyHint}</p>
            <button type="button" onClick={place.reset} className={`mt-4 ${BUTTON}`}>
              {PLACE_TEXT.reset}
            </button>
          </div>
        ) : (
          <>
            <div className="flex items-baseline justify-between">
              <h2 className="text-xl font-black tracking-tight">{PLACE_TEXT.count(place.total)}</h2>
              <span className="text-sm text-muted">{PLACE_TEXT.shown(place.items.length, place.total)}</span>
            </div>

            <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-3">
              {place.items.map((item) => (
                <PlaceCard key={item.id} place={item} onOpen={setOpened} />
              ))}
            </div>

            {place.hasMore && (
              <div className="flex flex-col items-center gap-2 pt-2">
                {place.moreError && (
                  <p role="alert" className="text-sm text-primary">
                    {PLACE_TEXT.moreError} — {place.moreError}
                  </p>
                )}
                <button type="button" onClick={place.loadMore} disabled={place.loadingMore} className={BUTTON}>
                  {place.loadingMore ? PLACE_TEXT.loadingMore : place.moreError ? PLACE_TEXT.retry : PLACE_TEXT.more}
                </button>
              </div>
            )}
          </>
        )}
      </section>

      <p className="text-center text-xs text-muted">{PLACE_TEXT.sourceNote}</p>

      {opened && <PlaceSheet key={opened.id} place={opened} onClose={close} onOpenPlace={setOpened} />}
    </div>
  );
}
