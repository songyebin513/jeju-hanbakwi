// 목록 바로 위 거르기 줄: 종류(개수 포함) · 지역 · 분위기를 가로 칩 줄 세 개로 둡니다.
// 좁은 화면에서는 각 줄을 가로로 밀어 봅니다.
import { SHOP_AREAS, SHOP_CATEGORIES, type ShopMood } from "@/lib/shops";
import { SHOP_TEXT } from "@/lib/brand";
import { ShopMoodChips } from "./ShopMoodChips";
import { CATEGORY_ICON } from "./shopStyle";

type Props = {
  category: string;
  counts: Record<string, number>;
  onCategory: (category: string) => void;
  area: string;
  onArea: (area: string) => void;
  moods: ShopMood[];
  onToggleMood: (mood: ShopMood) => void;
};

const ROW = "no-scrollbar -mx-4 flex gap-2 overflow-x-auto px-4 md:mx-0 md:flex-wrap md:px-0";

// 고른 칩은 짙게 칠하고, 아닌 칩은 테두리만 둡니다
function chipClass(on: boolean) {
  return `inline-flex h-9 shrink-0 items-center gap-1.5 rounded-pill px-4 text-sm font-semibold transition-colors ${
    on ? "bg-ink text-sand" : "border border-line bg-surface text-ink hover:bg-tile"
  }`;
}

export function ShopFilterBar({ category, counts, onCategory, area, onArea, moods, onToggleMood }: Props) {
  return (
    <div className="space-y-3">
      <div role="group" aria-label="가게 종류" className={ROW}>
        {SHOP_CATEGORIES.map((name) => {
          const Icon = CATEGORY_ICON[name];
          const on = category === name;
          return (
            <button key={name} type="button" aria-pressed={on} onClick={() => onCategory(name)} className={chipClass(on)}>
              <Icon size={16} aria-hidden="true" />
              {name}
              <span className="font-normal opacity-70">{counts[name] ?? 0}</span>
            </button>
          );
        })}
      </div>
      <div role="group" aria-label="지역" className={ROW}>
        {SHOP_AREAS.map((name) => (
          <button key={name} type="button" aria-pressed={area === name} onClick={() => onArea(name)} className={chipClass(area === name)}>
            {name}
          </button>
        ))}
      </div>
      <div className="flex flex-col gap-2 pt-1 md:flex-row md:items-center md:gap-3">
        <p className="shrink-0 text-sm font-bold text-muted">{SHOP_TEXT.moodTitle}</p>
        <ShopMoodChips selected={moods} onToggle={onToggleMood} />
      </div>
    </div>
  );
}
