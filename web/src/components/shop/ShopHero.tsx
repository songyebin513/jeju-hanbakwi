// 첫 화면 맨 위: 화면 폭을 가득 채우는 큰 제목 한 줄 + 가운데 검색창(입력 + 짙은 버튼).
// 입력하는 대로 아래 목록이 걸러지고, 버튼을 누르면 목록으로 내려갑니다.
import { Search, X } from "lucide-react";
import { LANDING_TEXT, SHOP_TEXT } from "@/lib/brand";
import { scrollToId } from "@/components/landing/scrollTo";

type Props = { q: string; onQ: (q: string) => void };

export function ShopHero({ q, onQ }: Props) {
  return (
    <div className="space-y-8 text-center">
      <div className="space-y-3">
        <p className="font-serif text-xl italic text-primary md:text-2xl">{SHOP_TEXT.kicker}</p>
        <h1 className="break-keep text-4xl font-black leading-[1.05] tracking-tighter md:text-7xl">{LANDING_TEXT.headline}</h1>
        <p className="mx-auto max-w-2xl break-keep text-muted md:text-lg">{SHOP_TEXT.description}</p>
      </div>

      <form
        role="search"
        onSubmit={(event) => {
          event.preventDefault();
          scrollToId("shops");
        }}
        className="mx-auto flex max-w-2xl items-center gap-2 rounded-card border border-line bg-surface p-2 pl-4 shadow-sm"
      >
        <Search size={20} className="shrink-0 text-muted" aria-hidden="true" />
        <input
          type="search"
          value={q}
          onChange={(event) => onQ(event.target.value)}
          placeholder={SHOP_TEXT.searchPlaceholder}
          aria-label="가게 검색"
          className="h-11 min-w-0 flex-1 bg-transparent outline-none placeholder:text-muted [&::-webkit-search-cancel-button]:hidden"
        />
        {q && (
          <button type="button" onClick={() => onQ("")} aria-label="검색어 지우기" className="text-muted hover:text-ink">
            <X size={18} />
          </button>
        )}
        <button type="submit" className="h-11 shrink-0 rounded-pill bg-ink px-5 text-sm font-bold text-sand hover:bg-primary">
          {LANDING_TEXT.searchButton}
        </button>
      </form>

      <span className="inline-block -rotate-1 rounded-sm bg-sticker px-2.5 py-1 text-xs font-black text-sticker-ink">
        {SHOP_TEXT.sampleBadge}
      </span>
    </div>
  );
}
