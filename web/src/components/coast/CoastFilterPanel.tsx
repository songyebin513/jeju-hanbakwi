// 거르기 판: 지역 · 즐길 거리 · 풍경 · 가기 좋은 때를 네 칸에 글자 목록으로 펼쳐 둡니다.
// 칸마다 하나만 고를 수 있고, 고른 것을 다시 누르면 풀립니다.
import { FILTER_GROUPS, type CoastFilters, type FilterKey } from "@/lib/coast";

type Props = {
  filters: CoastFilters;
  onToggle: (key: FilterKey, value: string) => void;
};

export function CoastFilterPanel({ filters, onToggle }: Props) {
  return (
    // 좁은 화면에서는 칸마다 글자를 옆으로 이어 붙여(줄바꿈) 카드가 빨리 보이게 하고,
    // 넓은 화면(md 이상)에서는 네 칸에 세로 목록으로 펼칩니다.
    <div className="grid gap-x-6 gap-y-4 md:grid-cols-4 md:gap-y-6">
      {FILTER_GROUPS.map((group) => (
        <fieldset key={group.key}>
          <legend className="mb-1 text-xs font-medium text-muted md:mb-2">{group.label}</legend>
          <ul className="flex flex-wrap gap-x-4 md:block md:space-y-1">
            {group.options.map((option) => {
              const selected = filters[group.key] === option;
              return (
                <li key={option}>
                  <button
                    type="button"
                    aria-pressed={selected}
                    onClick={() => onToggle(group.key, option)}
                    className={`text-left text-[15px] leading-7 transition-colors md:text-base ${
                      selected ? "font-bold text-primary" : "font-semibold text-ink hover:text-primary"
                    }`}
                  >
                    {option}
                    {selected && <span className="ml-1.5 inline-block size-1.5 rounded-pill bg-primary align-middle" />}
                  </button>
                </li>
              );
            })}
          </ul>
        </fieldset>
      ))}
    </div>
  );
}
