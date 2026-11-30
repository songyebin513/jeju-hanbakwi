// 분위기 거르기 칩. 여러 개를 함께 고를 수 있고, 고른 칩은 그 분위기 색으로 칠해지고 체크 표시가 붙습니다.
// (Material 3 의 "필터 칩": 모서리 8px, 고르면 앞에 체크)
import { Check } from "lucide-react";
import { SHOP_MOODS, type ShopMood } from "@/lib/shops";
import { MOOD_STYLE } from "./shopStyle";

type Props = { selected: ShopMood[]; onToggle: (mood: ShopMood) => void };

export function ShopMoodChips({ selected, onToggle }: Props) {
  return (
    <div className="flex flex-wrap gap-2" role="group" aria-label="분위기">
      {SHOP_MOODS.map(({ mood, label }) => {
        const on = selected.includes(mood);
        return (
          <button
            key={mood}
            type="button"
            aria-pressed={on}
            onClick={() => onToggle(mood)}
            className={`inline-flex h-8 items-center gap-1.5 rounded-lg border px-3 text-sm font-semibold transition-colors ${
              on ? MOOD_STYLE[mood].chip : "border-line bg-surface text-ink hover:bg-tile"
            }`}
          >
            {on ? <Check size={16} aria-hidden="true" /> : <span className={`size-2.5 rounded-full ${MOOD_STYLE[mood].dot}`} />}
            {label}
          </button>
        );
      })}
    </div>
  );
}
