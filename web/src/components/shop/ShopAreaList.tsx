// 지역 고르기. 넓은 화면(lg 이상)에서는 레일 옆 세로 목록(고른 줄은 알약 모양으로 칠함),
// 그보다 좁으면 가로 칩 줄이 됩니다. (Material 3 사이트의 두 번째 메뉴 목록 모양)
import { SHOP_AREAS } from "@/lib/shops";

type Props = { value: string; onChange: (area: string) => void };

export function ShopAreaList({ value, onChange }: Props) {
  return (
    <div role="group" aria-label="지역" className="no-scrollbar -mx-4 flex gap-2 overflow-x-auto px-4 lg:sticky lg:top-6 lg:mx-0 lg:flex-col lg:gap-1 lg:px-0">
      <p className="hidden px-4 pb-2 text-xs font-medium text-muted lg:block">지역</p>
      {SHOP_AREAS.map((name) => {
        const active = value === name;
        return (
          <button
            key={name}
            type="button"
            aria-pressed={active}
            onClick={() => onChange(name)}
            className={`shrink-0 rounded-pill px-4 py-2 text-left text-sm font-semibold transition-colors lg:py-2.5 ${
              active ? "bg-mood-sea text-mood-sea-ink" : "border border-line bg-surface text-ink hover:bg-tile lg:border-0 lg:bg-transparent"
            }`}
          >
            {name}
          </button>
        );
      })}
    </div>
  );
}
