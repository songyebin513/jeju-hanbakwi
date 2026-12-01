// 맨 위 큰 판: 제목 · 설명 · "학습용 예시" 표시 · 검색창.
// 레트로 잡지 표지처럼 빨간 판 위에 크림색 큰 제목, 기울인 세리프 장식 글씨,
// 오른쪽에는 비스듬히 붙인 사진 액자와 풀빛 스티커를 콜라주처럼 겹쳐 둡니다.
import { Search, X } from "lucide-react";
import { SHOP_TEXT } from "@/lib/brand";

type Props = { q: string; onQ: (q: string) => void };

// 장식 스티커에 적을 낱말 (분위기를 짧게 보여 주는 장식일 뿐, 누를 수는 없습니다)
const STICKERS = ["#바다", "#귤빛", "#오름"];

export function ShopHero({ q, onQ }: Props) {
  return (
    <section className="relative overflow-hidden rounded-hero bg-primary p-6 text-sand md:p-10">
      {/* 장식 콜라주: 글자를 가리지 않게 오른쪽에만, 좁은 화면에서는 숨깁니다 */}
      <div aria-hidden="true" className="pointer-events-none absolute inset-y-0 right-0 hidden w-[38%] lg:block">
        <span className="absolute right-16 top-8 h-40 w-32 rotate-3 border-[6px] border-sand bg-mood-sea shadow-lg" />
        <span className="absolute right-40 top-36 h-32 w-28 -rotate-6 border-[6px] border-sand bg-mood-tangerine shadow-lg" />
        <span className="absolute bottom-6 right-10 h-28 w-36 rotate-2 border-[6px] border-sand bg-mood-forest shadow-lg" />
        {STICKERS.map((word, index) => (
          <span
            key={word}
            className={`absolute rounded-sm bg-sticker px-2 py-0.5 text-xs font-black text-sticker-ink shadow ${
              index === 0 ? "right-12 top-6 -rotate-6" : index === 1 ? "right-48 top-32 rotate-3" : "bottom-28 right-6 -rotate-3"
            }`}
          >
            {word}
          </span>
        ))}
      </div>

      {/* 넓은 화면에서는 오른쪽 콜라주(38%)와 겹치지 않게 글자 폭을 줄입니다 */}
      <div className="relative max-w-xl space-y-4 lg:max-w-[58%]">
        <span className="inline-block -rotate-1 rounded-sm bg-sticker px-2.5 py-1 text-xs font-black text-sticker-ink">
          {SHOP_TEXT.sampleBadge}
        </span>
        <p className="font-serif text-2xl italic md:text-3xl">{SHOP_TEXT.kicker}</p>
        <h1 className="break-keep text-3xl font-black leading-[1.05] tracking-tight md:text-5xl">{SHOP_TEXT.title}</h1>
        <p className="break-keep text-sand/85 md:text-lg">{SHOP_TEXT.description}</p>

        <label className="flex h-14 items-center gap-3 rounded-pill bg-sand px-5 text-ink">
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
