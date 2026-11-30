"use client";

// 해안 미리 보기: 탭 + 검색 → 거르기 판 → 정렬 줄 → 사진 카드 격자 → (누르면) 미리 보기 창
// 화면은 조립만 하고, 상태는 hooks/useCoastBrowse, 계산은 lib/coast.ts 가 맡습니다.
import { X } from "lucide-react";
import { CoastCard } from "@/components/coast/CoastCard";
import { CoastFilterPanel } from "@/components/coast/CoastFilterPanel";
import { CoastPreview } from "@/components/coast/CoastPreview";
import { CoastToolbar } from "@/components/coast/CoastToolbar";
import { useCoastBrowse } from "@/hooks/useCoastBrowse";
import { COAST_SORTS, type FilterKey } from "@/lib/coast";
import { COAST_TEXT } from "@/lib/brand";

export default function CoastPage() {
  const coast = useCoastBrowse();
  const active = Object.entries(coast.filters) as [FilterKey, string][];

  return (
    <div className="space-y-8">
      <section className="space-y-2 pt-2">
        <h1 className="break-keep text-2xl font-extrabold md:text-3xl">{COAST_TEXT.title}</h1>
        <p className="text-muted">{COAST_TEXT.description}</p>
      </section>

      <section className="space-y-7 rounded-card border border-line bg-surface p-5 md:p-7">
        <CoastToolbar kind={coast.kind} counts={coast.counts} onKind={coast.setKind} q={coast.q} onQ={coast.setQ} />
        <CoastFilterPanel filters={coast.filters} onToggle={coast.toggle} />
      </section>

      <section aria-label="해안 목록" className="space-y-5">
        <div className="flex flex-wrap items-center gap-x-5 gap-y-3">
          <div className="flex gap-4" role="group" aria-label="정렬">
            {COAST_SORTS.map((name) => (
              <button
                key={name}
                type="button"
                aria-pressed={coast.sort === name}
                onClick={() => coast.setSort(name)}
                className={`border-b-2 pb-0.5 text-sm font-semibold ${
                  coast.sort === name ? "border-ink text-ink" : "border-transparent text-muted hover:text-ink"
                }`}
              >
                {name}
              </button>
            ))}
          </div>

          <div className="flex flex-1 flex-wrap items-center justify-end gap-2">
            {active.map(([key, value]) => (
              <button
                key={key}
                type="button"
                onClick={() => coast.toggle(key, value)}
                className="inline-flex items-center gap-1 rounded-pill bg-primary px-3 py-1 text-xs font-semibold text-white hover:bg-primary-dark"
              >
                {value} <X size={12} aria-label="풀기" />
              </button>
            ))}
            <span className="text-sm text-muted">{coast.items.length}곳</span>
          </div>
        </div>

        {coast.items.length === 0 ? (
          <div className="rounded-card border border-dashed border-line bg-surface px-6 py-14 text-center">
            <p className="font-bold">{COAST_TEXT.emptyTitle}</p>
            <p className="mt-1 text-sm text-muted">{COAST_TEXT.emptyHint}</p>
            <button
              type="button"
              onClick={coast.clearFilters}
              className="mt-4 rounded-pill bg-primary px-4 py-2 text-sm font-semibold text-white hover:bg-primary-dark"
            >
              조건 모두 지우기
            </button>
          </div>
        ) : (
          <div className="grid gap-x-6 gap-y-9 sm:grid-cols-2 lg:grid-cols-3">
            {coast.items.map((spot) => (
              <CoastCard key={spot.id} spot={spot} onOpen={coast.open} />
            ))}
          </div>
        )}
      </section>

      {coast.opened && <CoastPreview spot={coast.opened} onClose={coast.close} onOpen={coast.open} />}
    </div>
  );
}
