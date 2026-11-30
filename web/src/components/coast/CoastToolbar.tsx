// 맨 위 줄: 왼쪽은 명소 / 포구 탭, 가운데는 알약 모양 검색창.
// (디자인 참고 사이트들이 쓰는 "탭 + 가운데 검색" 배치를 따랐습니다)
import { Search, X } from "lucide-react";
import { COAST_KINDS, type CoastKind } from "@/lib/coast";
import { COAST_TEXT } from "@/lib/brand";

type Props = {
  kind: CoastKind;
  counts: Record<CoastKind, number>;
  onKind: (kind: CoastKind) => void;
  q: string;
  onQ: (q: string) => void;
};

export function CoastToolbar({ kind, counts, onKind, q, onQ }: Props) {
  return (
    <div className="flex flex-col gap-3 md:flex-row md:items-center md:gap-6">
      <div role="tablist" aria-label="해안 종류" className="flex gap-5">
        {COAST_KINDS.map((name) => (
          <button
            key={name}
            role="tab"
            type="button"
            aria-selected={kind === name}
            onClick={() => onKind(name)}
            className={`border-b-2 pb-1 text-base font-bold transition-colors ${
              kind === name ? "border-ink text-ink" : "border-transparent text-muted hover:text-ink"
            }`}
          >
            {name === "명소" ? "해안 명소" : "포구"}
            <span className="ml-1 text-xs font-medium text-muted">{counts[name]}</span>
          </button>
        ))}
      </div>

      <label className="flex flex-1 items-center gap-2 rounded-pill bg-tile px-4 py-2.5 md:mx-auto md:max-w-md">
        <Search size={16} className="text-muted" aria-hidden="true" />
        <input
          type="search"
          value={q}
          onChange={(event) => onQ(event.target.value)}
          placeholder={COAST_TEXT.searchPlaceholder}
          aria-label="해안 검색"
          className="min-w-0 flex-1 bg-transparent text-sm outline-none placeholder:text-muted [&::-webkit-search-cancel-button]:hidden"
        />
        {q && (
          <button type="button" onClick={() => onQ("")} aria-label="검색어 지우기" className="text-muted hover:text-ink">
            <X size={16} />
          </button>
        )}
      </label>
    </div>
  );
}
