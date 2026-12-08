"use client";

// 첫 화면 = 실제 가게 목록을 담은 에디토리얼 페이지:
// [HERO 큰 제목 + 풍경] → [EXPLORE 종류 판 3개] → [SEARCH & FILTER 검색 · 종류 · 지역] → [JEJU MAP 지역 지도]
// → [CURATED PICKS 추천 공간] → [ALL PLACES 가게 카드 격자 · 더 보기] → (누르면) 옆 시트
// 화면은 조립만 하고, 상태·불러오기는 hooks/usePlaces · hooks/useExplore, 서버 호출은 lib/api.ts, 계산은 lib/places.ts 가 맡습니다.
// 불러오는 중 · 오류(서버 꺼짐) · 결과 없음 · 더 불러오기 실패 상태를 모두 보여 줍니다.
import { Suspense, useCallback, useEffect, useState } from "react";
import { useSearchParams } from "next/navigation";
import { AlertCircle, Loader2, Search, X } from "lucide-react";
import { CuratedPicks } from "@/components/home/CuratedPicks";
import { ExploreJeju } from "@/components/home/ExploreJeju";
import { HomeHero } from "@/components/home/HomeHero";
import { PlaceCard } from "@/components/place/PlaceCard";
import { PlaceAreaMap } from "@/components/place/PlaceAreaMap";
import { PlaceChips } from "@/components/place/PlaceChips";
import { PlaceSheet } from "@/components/place/PlaceSheet";
import { useExplore } from "@/hooks/useExplore";
import { usePlaces } from "@/hooks/usePlaces";
import { HOME_TEXT, PLACE_TEXT } from "@/lib/brand";
import { categoryFromParam, PLACE_AREAS, PLACE_CATEGORIES, type Place } from "@/lib/places";

const BUTTON = "border border-ink px-6 py-3 text-sm font-semibold hover:bg-ink hover:text-sand disabled:opacity-60";
const EXPLORE_KINDS = HOME_TEXT.explore.map((item) => item.category);

// 섹션 제목 왼쪽의 작은 번호 + 영문 이름
function SectionLabel({ index, title, lead }: { index: string; title: string; lead: string }) {
  return (
    <div className="space-y-2">
      <p className="eyebrow text-muted">{index}</p>
      <h2 className="headline font-display text-4xl font-medium uppercase md:text-5xl">{title}</h2>
      <p className="break-keep text-sm text-muted">{lead}</p>
    </div>
  );
}

// useSearchParams 는 Suspense 안에서만 미리 그릴 수 있어서(next build), 실제 화면을 한 겹 감쌉니다
export default function HomePage() {
  return (
    <Suspense>
      <Home />
    </Suspense>
  );
}

function Home() {
  const place = usePlaces();
  const explore = useExplore(EXPLORE_KINDS);
  // 카드를 누르면 그 가게를 시트로 엽니다. 닫기 함수는 시트의 Esc 처리(useEffect)가 매번 다시 걸리지 않게 고정합니다.
  const [opened, setOpened] = useState<Place | null>(null);
  const close = useCallback(() => setOpened(null), []);

  // 머리띠 메뉴(SHOP · CRAFT · EXHIBITION)는 ?type= 으로 와서 종류 칩을 바꿉니다
  const type = useSearchParams().get("type");
  const { setCategory } = place;
  useEffect(() => {
    const category = categoryFromParam(type);
    if (category) setCategory(category);
  }, [type, setCategory]);

  // EXPLORE 판 · VIEW ALL: 종류를 고르고 가게 목록으로 내려갑니다
  const goToList = (category: string | null) => {
    if (category) setCategory(category);
    else place.reset(); // VIEW ALL: 종류 · 지역 · 검색어를 모두 풀고 전체 목록
    document.getElementById("places")?.scrollIntoView({ behavior: "smooth", block: "start" });
  };

  // 지도에서 지역을 고르면 그 지역 가게 목록으로 내려갑니다. 선택을 푸는 것(전체 지역)은 지도에 머뭅니다.
  const pickArea = (area: string) => {
    place.setArea(area);
    if (area !== "전체 지역") document.getElementById("places")?.scrollIntoView({ behavior: "smooth", block: "start" });
  };

  return (
    <div className="space-y-24 md:space-y-36">
      <HomeHero />

      <ExploreJeju counts={explore.counts} onPick={goToList} onAll={() => goToList(null)} />

      {/* SEARCH & FILTER: 왼쪽 제목 · 오른쪽 밑줄 검색 + 종류 · 지역 칩 */}
      <section id="search" aria-label={HOME_TEXT.searchTitle} className="grid scroll-mt-6 gap-8 border-t border-ink pt-6 md:grid-cols-[1fr_2.4fr] md:gap-10 [&>*]:min-w-0">
        <SectionLabel index="—" title={HOME_TEXT.searchTitle} lead={HOME_TEXT.searchLead} />
        <div className="space-y-8">
          <label className="flex h-14 items-center gap-3 border-b border-ink text-ink">
            <Search size={22} strokeWidth={1.5} aria-hidden="true" />
            <input
              type="search"
              value={place.q}
              onChange={(event) => place.setQ(event.target.value)}
              placeholder={PLACE_TEXT.searchPlaceholder}
              aria-label="가게 이름 검색"
              maxLength={50}
              className="min-w-0 flex-1 bg-transparent text-lg outline-none placeholder:text-muted md:text-2xl [&::-webkit-search-cancel-button]:hidden"
            />
            {place.q && (
              <button type="button" onClick={() => place.setQ("")} aria-label="검색어 지우기" className="text-muted hover:text-ink">
                <X size={20} />
              </button>
            )}
          </label>
          <div className="grid gap-6 lg:grid-cols-[1fr_2fr] [&>*]:min-w-0">
            <PlaceChips label={PLACE_TEXT.categoryLabel} options={PLACE_CATEGORIES} value={place.category} onChange={place.setCategory} />
            <PlaceChips label={PLACE_TEXT.areaLabel} options={PLACE_AREAS} value={place.area} onChange={place.setArea} />
          </div>
        </div>
      </section>

      {/* 지도(개략도): 지역마다 가게 수, 누르면 지역 칩과 같이 그 지역으로 거릅니다 */}
      <PlaceAreaMap category={place.category} q={place.searchQ} area={place.area} onSelect={pickArea} />

      <CuratedPicks status={explore.status} picks={explore.picks} onOpen={setOpened} onRetry={explore.retry} />

      <section id="places" className="scroll-mt-6 space-y-8 border-t border-ink pt-6" aria-live="polite">
        {place.status === "loading" ? (
          <p role="status" className="flex items-center justify-center gap-2 py-16 text-muted">
            <Loader2 className="animate-spin" size={20} aria-hidden="true" />
            {PLACE_TEXT.loading}
          </p>
        ) : place.status === "error" ? (
          <div role="alert" className="border-y border-line px-6 py-14 text-center">
            <AlertCircle className="mx-auto text-primary" size={32} aria-hidden="true" />
            <p className="mt-2 font-bold">{PLACE_TEXT.errorTitle}</p>
            <p className="mt-1 text-sm text-muted">{place.error}</p>
            <button type="button" onClick={place.retry} className={`mt-4 ${BUTTON}`}>
              {PLACE_TEXT.retry}
            </button>
          </div>
        ) : place.items.length === 0 ? (
          <div className="border-y border-line px-6 py-14 text-center">
            <p className="font-bold">{PLACE_TEXT.emptyTitle}</p>
            <p className="mt-1 text-sm text-muted">{PLACE_TEXT.emptyHint}</p>
            <button type="button" onClick={place.reset} className={`mt-4 ${BUTTON}`}>
              {PLACE_TEXT.reset}
            </button>
          </div>
        ) : (
          <>
            <div className="flex flex-wrap items-end justify-between gap-4">
              <h2 className="headline font-display text-5xl font-medium uppercase md:text-7xl">
                {HOME_TEXT.listTitle} <sup className="align-super font-serif text-2xl font-normal normal-case italic tracking-normal text-primary md:text-4xl">{PLACE_TEXT.count(place.total)}</sup>
              </h2>
              <span className="text-sm text-muted">{PLACE_TEXT.shown(place.items.length, place.total)}</span>
            </div>

            <div className="grid grid-cols-2 gap-x-4 gap-y-8 sm:gap-x-6 sm:gap-y-10 lg:grid-cols-3 xl:grid-cols-4">
              {place.items.map((item) => (
                <PlaceCard key={item.id} place={item} onOpen={setOpened} />
              ))}
            </div>

            {place.hasMore && (
              <div className="flex flex-col items-center gap-2 pt-6">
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

      <p className="mx-auto max-w-3xl break-keep text-center text-xs text-muted">{PLACE_TEXT.sourceNote}</p>

      {opened && <PlaceSheet key={opened.id} place={opened} onClose={close} onOpenPlace={setOpened} />}
    </div>
  );
}
