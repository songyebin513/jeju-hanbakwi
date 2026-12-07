// EXPLORE JEJU: SHOP · SOUVENIR · STUDIO · EXHIBITION 네 판. 누르면 그 종류로 걸러 아래 가게 목록으로 내려갑니다.
// 가게 사진은 쓰지 않기로 해서(저작권) 종류별 차분한 색 판 + 가는 선 아이콘 + 기울인 세리프 낱말로 그립니다.
// 개수는 서버 GET /places 의 total (불러오기 전 · 실패 때는 숫자를 숨김).
import { ArrowRight, ArrowUpRight } from "lucide-react";
import { PLACE_STYLE } from "@/components/place/placeStyle";
import { HOME_TEXT } from "@/lib/brand";
import type { PlaceCategory } from "@/lib/places";

type Props = {
  counts: Record<string, number>;
  onPick: (category: string) => void;
  onAll: () => void;
};

// 비대칭: 판마다 내려 놓는 높이를 달리해 계단처럼
const OFFSET = ["", "md:mt-20", "md:mt-8", "md:mt-24"];

export function ExploreJeju({ counts, onPick, onAll }: Props) {
  return (
    <section aria-labelledby="explore-title" className="space-y-8">
      <div className="flex items-end gap-6">
        <h2 id="explore-title" className="headline font-display text-5xl font-medium uppercase md:text-7xl">
          {HOME_TEXT.exploreTitle.split(" ").map((word) => (
            <span key={word} className="block">{word}</span>
          ))}
        </h2>
        <span aria-hidden="true" className="mb-3 hidden h-px flex-1 bg-ink/30 md:block" />
        <button type="button" onClick={onAll} className="eyebrow mb-2 ml-auto flex items-center gap-2 hover:text-primary md:ml-0">
          {HOME_TEXT.exploreMore} <ArrowRight size={14} strokeWidth={1.5} />
        </button>
      </div>
      <p className="break-keep text-sm text-muted">{HOME_TEXT.exploreLead}</p>

      {/* 좁은 화면: 가로로 밀어 보기 / 중간 화면: 두 칸 / 넓은 화면: 네 칸 */}
      <div className="no-scrollbar -mx-5 flex snap-x snap-mandatory scroll-px-5 gap-4 overflow-x-auto px-5 md:mx-0 md:grid md:grid-cols-2 md:gap-6 lg:grid-cols-4 md:overflow-visible md:px-0">
        {HOME_TEXT.explore.map((item, i) => {
          const style = PLACE_STYLE[item.category as PlaceCategory];
          const Icon = style.icon;
          const count = counts[item.category];
          return (
            <button
              key={item.label}
              type="button"
              onClick={() => onPick(item.category)}
              aria-label={HOME_TEXT.exploreGo(item.category)}
              className={`group relative w-[72%] shrink-0 snap-start text-left md:w-auto ${OFFSET[i]}`}
            >
              <div aria-hidden="true" className={`aura relative aspect-[4/5] overflow-hidden ${style.panel} ${style.ink}`}>
                <span className="absolute left-5 right-5 top-5 font-serif text-3xl italic leading-tight opacity-70">{style.word}</span>
                <Icon
                  size={130}
                  strokeWidth={0.6}
                  className="absolute left-1/2 top-1/2 -translate-x-1/2 -translate-y-1/2 opacity-70 transition-transform duration-500 group-hover:scale-105"
                />
                <span className="absolute inset-x-0 bottom-0 flex items-center justify-between border-t border-ink/15 bg-sand/70 text-ink px-5 py-4 backdrop-blur-sm">
                  <span className="font-display text-lg font-medium tracking-wide">{item.label}</span>
                  <ArrowUpRight size={20} strokeWidth={1.25} className="transition-transform group-hover:-translate-y-0.5 group-hover:translate-x-0.5" />
                </span>
              </div>
              <span className="mt-3 flex items-baseline justify-between gap-2 text-sm">
                <span className="break-keep text-muted">{item.category} · {item.note}</span>
                {count != null && <span className="eyebrow shrink-0">{HOME_TEXT.exploreCount(count)}</span>}
              </span>
            </button>
          );
        })}
      </div>
    </section>
  );
}
