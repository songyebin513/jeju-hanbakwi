// 종류 고르기. 넓은 화면에서는 왼쪽 세로 레일(아이콘 + 알약 표시 + 이름),
// 좁은 화면에서는 위쪽 가로 줄로 바뀝니다. (Material 3 사이트의 내비게이션 레일 모양)
import { SHOP_CATEGORIES } from "@/lib/shops";
import { CATEGORY_ICON } from "./shopStyle";

type Props = { value: string; counts: Record<string, number>; onChange: (category: string) => void };

export function ShopRail({ value, counts, onChange }: Props) {
  return (
    <nav aria-label="가게 종류" className="no-scrollbar -mx-4 flex gap-1 overflow-x-auto px-4 md:sticky md:top-6 md:mx-0 md:flex-col md:gap-3 md:overflow-visible md:px-0">
      {SHOP_CATEGORIES.map((name) => {
        const Icon = CATEGORY_ICON[name];
        const active = value === name;
        return (
          <button
            key={name}
            type="button"
            aria-pressed={active}
            onClick={() => onChange(name)}
            className="group flex shrink-0 flex-col items-center gap-1 px-1 text-xs font-semibold md:w-20"
          >
            <span
              className={`flex h-8 w-14 items-center justify-center rounded-pill transition-colors ${
                active ? "bg-primary text-white" : "text-ink group-hover:bg-tile"
              }`}
            >
              <Icon size={18} aria-hidden="true" />
            </span>
            <span className={active ? "text-ink" : "text-muted"}>
              {name}
              <span className="ml-0.5 font-normal text-muted">{counts[name] ?? 0}</span>
            </span>
          </button>
        );
      })}
    </nav>
  );
}
