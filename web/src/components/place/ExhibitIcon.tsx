// 전시 아이콘: 액자(해 · 산 그림)와 그 아래 안내 기둥 둘 + 늘어진 줄. lucide 아이콘에는 이런 모양이 없어 직접 그렸습니다.
// 카드 · EXPLORE 에서는 선 아이콘으로, 가게 시트에서는 같은 모양(EXHIBIT_SHAPE)을 젤리로 그립니다(PlaceArt.tsx).
// 24 × 24 칸, lucide 와 같은 props(size · strokeWidth · className)를 받아 같은 자리에 바로 쓸 수 있습니다.
export const EXHIBIT_SHAPE = {
  // 속이 차는 모양: 액자 · 기둥 둘
  body: [
    "M4 2h16a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V3a1 1 0 0 1 1-1z",
    "M4.5 17.5a1.5 1.5 0 0 1 3 0V20.5a1.5 1.5 0 0 1-3 0z",
    "M16.5 17.5a1.5 1.5 0 0 1 3 0V20.5a1.5 1.5 0 0 1-3 0z",
  ],
  // 선으로만 그리는 모양: 해 · 산 · 늘어진 줄
  lines: ["M13.6 6a1.6 1.6 0 1 1-3.2 0 1.6 1.6 0 0 1 3.2 0z", "M3 11l5-3.5 4 3 3-2 6 3.5", "M7.5 19C9 22.5 15 22.5 16.5 19"],
};

type Props = { size?: number | string; strokeWidth?: number | string; className?: string };

export function ExhibitIcon({ size = 24, strokeWidth = 2, className }: Props) {
  return (
    <svg
      xmlns="http://www.w3.org/2000/svg"
      width={size}
      height={size}
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth={strokeWidth}
      strokeLinecap="round"
      strokeLinejoin="round"
      className={className}
      aria-hidden="true"
    >
      {[...EXHIBIT_SHAPE.body, ...EXHIBIT_SHAPE.lines].map((d) => (
        <path key={d} d={d} />
      ))}
    </svg>
  );
}
