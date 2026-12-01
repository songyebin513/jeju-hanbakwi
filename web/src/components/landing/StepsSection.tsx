// 01 · 02 · 03 단계 안내: 위쪽 큰 제목, 아래에 가는 선 위로 번호 · 제목 · 설명 세 칸.
import { STEPS_TEXT } from "@/lib/brand";

export function StepsSection() {
  return (
    <div className="space-y-10">
      <h2 className="max-w-md break-keep text-3xl font-black leading-tight tracking-tight md:text-5xl">{STEPS_TEXT.title}</h2>
      <ol className="grid gap-8 md:grid-cols-3">
        {STEPS_TEXT.steps.map((step, index) => (
          <li key={step.title} className="space-y-2 border-t border-ink/20 pt-4">
            {/* 번호는 크고 옅게: 순서는 한눈에 보이되 제목보다 튀지 않게 */}
            <span className="block text-4xl font-light text-ink/30">{String(index + 1).padStart(2, "0")}</span>
            <h3 className="text-lg font-black">{step.title}</h3>
            <p className="break-keep text-sm leading-6 text-muted">{step.body}</p>
          </li>
        ))}
      </ol>
    </div>
  );
}
