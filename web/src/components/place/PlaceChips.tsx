// 고르기 칩 한 줄(종류 · 지역에 함께 씁니다). 좁은 화면에서는 가로로 밀어 보고, 넓은 화면에서는 줄을 바꿔 다 보여 줍니다.
type Props = {
  label: string;
  options: string[];
  value: string;
  onChange: (value: string) => void;
};

export function PlaceChips({ label, options, value, onChange }: Props) {
  return (
    <div className="space-y-2">
      <p className="text-xs font-medium text-muted">{label}</p>
      <div role="group" aria-label={label} className="no-scrollbar -mx-4 flex gap-2 overflow-x-auto px-4 md:mx-0 md:flex-wrap md:px-0">
        {options.map((option) => {
          const active = value === option;
          return (
            <button
              key={option}
              type="button"
              aria-pressed={active}
              onClick={() => onChange(option)}
              className={`shrink-0 rounded-pill px-4 py-2 text-sm font-semibold transition-colors ${
                active ? "bg-primary text-sand" : "border border-line bg-surface text-ink hover:bg-tile"
              }`}
            >
              {option}
            </button>
          );
        })}
      </div>
    </div>
  );
}
