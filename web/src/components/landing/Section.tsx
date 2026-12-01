// 화면을 가로로 꽉 찬 띠(섹션)로 나누는 틀입니다. 띠마다 바탕색을 번갈아 바꿔 구역을 나눕니다.
// 안쪽 내용은 가운데 6xl 폭에 맞춥니다.
type Tone = "sand" | "tile" | "ink";

// Tailwind 는 통째로 적힌 클래스만 만들므로 바탕색 짝을 그대로 적어 둡니다
const TONE_CLASS: Record<Tone, string> = {
  sand: "bg-sand text-ink",
  tile: "bg-tile text-ink",
  ink: "bg-ink text-sand",
};

type Props = { tone?: Tone; id?: string; className?: string; children: React.ReactNode };

export function Section({ tone = "sand", id, className = "py-16 md:py-24", children }: Props) {
  return (
    // scroll-mt: 위에 붙은 메뉴에 가려지지 않게 이동 위치를 조금 내립니다
    <section id={id} className={`scroll-mt-16 ${TONE_CLASS[tone]}`}>
      <div className={`mx-auto max-w-6xl px-4 ${className}`}>{children}</div>
    </section>
  );
}
