// 맨 위 큰 판: 제목 · 설명 · "학습용 예시" 표시 · 검색창.
// 오른쪽의 둥근 도형들은 다섯 가지 분위기 색을 겹쳐 놓은 장식입니다. (Material 3 사이트의 머리 영역 느낌)
import { Search, X } from "lucide-react";
import { SHOP_TEXT } from "@/lib/brand";

type Props = { q: string; onQ: (q: string) => void };

export function ShopHero({ q, onQ }: Props) {
  return (
    <section className="relative overflow-hidden rounded-hero bg-surface p-6 md:p-10">
      {/* 장식 도형: 글자를 가리지 않게 오른쪽 바깥으로 반쯤 걸쳐 둡니다 */}
      <div aria-hidden="true" className="pointer-events-none absolute -right-16 -top-10 hidden h-[130%] w-[45%] sm:block">
        <span className="absolute right-24 top-6 size-44 rounded-[40%_60%_55%_45%] bg-mood-sea" />
        <span className="absolute right-0 top-24 size-52 rounded-[60%_40%_45%_55%] bg-mood-tangerine" />
        <span className="absolute bottom-6 right-40 size-36 rounded-full bg-mood-forest" />
        <span className="absolute bottom-16 right-8 size-24 rounded-[30%] rotate-12 bg-mood-canola" />
        <span className="absolute right-56 top-28 size-16 rounded-full bg-mood-stone" />
      </div>

      <div className="relative max-w-xl space-y-4">
        <span className="inline-block rounded-lg bg-mood-canola px-2.5 py-1 text-xs font-bold text-mood-canola-ink">
          {SHOP_TEXT.sampleBadge}
        </span>
        <h1 className="break-keep text-3xl font-extrabold leading-tight md:text-5xl">{SHOP_TEXT.title}</h1>
        <p className="break-keep text-muted md:text-lg">{SHOP_TEXT.description}</p>

        <label className="flex h-14 items-center gap-3 rounded-pill bg-tile px-5">
          <Search size={20} className="text-muted" aria-hidden="true" />
          <input
            type="search"
            value={q}
            onChange={(event) => onQ(event.target.value)}
            placeholder={SHOP_TEXT.searchPlaceholder}
            aria-label="가게 검색"
            className="min-w-0 flex-1 bg-transparent outline-none placeholder:text-muted [&::-webkit-search-cancel-button]:hidden"
          />
          {q && (
            <button type="button" onClick={() => onQ("")} aria-label="검색어 지우기" className="text-muted hover:text-ink">
              <X size={18} />
            </button>
          )}
        </label>
      </div>
    </section>
  );
}
