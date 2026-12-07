"use client";

// 첫 화면 머리: 아주 큰 코랄 영문 제목(FIND YOUR / JEJU, / FIND YOUR / VIBE 네 줄)이 오른쪽 큰 그림 위로 걸쳐 겹치는 비대칭 배치.
// "FIND YOUR JEJU," 는 산세리프 대문자, 마지막 단어(VIBE)만 기울인 세리프.
// 그림은 사진 대신 예전 첫 화면의 큰 오라(노랑 · 코랄 · 분홍 · 살구 · 하늘이 번지는 색 그림)이고, 01 · 02 · 03 을 누르면 색 배치가 바뀝니다.
import { useState } from "react";
import { HOME_TEXT, PLACE_TEXT } from "@/lib/brand";

// globals.css 의 .aura-hero-1 ~ 3 (Tailwind 가 찾을 수 있게 이름을 통째로 적음)
const SCENES = ["aura-hero-1", "aura-hero-2", "aura-hero-3"];

export function HomeHero() {
  const [scene, setScene] = useState(0);
  // "FIND YOUR JEJU, FIND YOUR VIBE" → ["FIND YOUR JEJU,", "FIND YOUR VIBE"] → 각 줄의 마지막 단어는 다음 줄로 (항상 네 줄)
  const lines = PLACE_TEXT.title.split(/(?<=,)\s+/);

  return (
    <section className="relative pt-2 md:pt-6">
      {/* 오른쪽 큰 오라 그림: 세 장을 겹쳐 두고 고른 것만 보이게 (바꿀 때 부드럽게 겹쳐 바뀜). 글자 없는 장식 */}
      <div
        aria-hidden="true"
        className="relative -mr-5 ml-auto aspect-[4/5] w-[72%] overflow-hidden sm:aspect-[5/4] md:-mr-10 md:aspect-auto md:h-[min(48rem,86vh)] md:w-[62%]"
      >
        {SCENES.map((name, i) => (
          <div
            key={name}
            className={`absolute inset-0 transition-opacity duration-700 ${name} ${scene === i ? "opacity-100" : "opacity-0"}`}
          />
        ))}
        <span className="absolute bottom-[6%] right-[6%] font-serif text-6xl italic text-white/90 md:bottom-auto md:top-[16%] md:text-9xl">
          {HOME_TEXT.heroScript}
        </span>
      </div>

      {/* 왼쪽 칸: 그림 위로 걸치는 네 줄 제목 → 서브 카피 → 짧은 세로줄 → 그림 번호 (넓은 화면은 오른쪽에 세로 구분선) */}
      <div className="pointer-events-none absolute inset-y-0 left-0 z-10 flex flex-col md:w-[38%] md:border-r md:border-ink/25 md:pr-8">
        <h1 className="headline mt-6 font-display text-[15vw] font-medium uppercase text-primary sm:text-[11vw] md:mt-[4%] md:text-[min(9vw,9.5rem)]">
          {lines.map((line, i) => {
            const words = line.split(" ");
            const last = words.pop();
            const isLast = i === lines.length - 1;
            return (
              <span key={line} className="block whitespace-nowrap">
                {words.join(" ")}
                <br />
                {isLast ? <span className="pr-[0.08em] font-serif font-normal italic tracking-normal">{last}</span> : last}
              </span>
            );
          })}
        </h1>

        <div className="pointer-events-auto mt-auto hidden space-y-5 pb-2 md:block">
          <HeroCaption scene={scene} onScene={setScene} />
        </div>
      </div>

      {/* 좁은 화면: 그림 아래에 서브 카피 · 그림 번호 */}
      <div className="mt-8 md:hidden">
        <HeroCaption scene={scene} onScene={setScene} />
      </div>
    </section>
  );
}

// 서브 카피(두 줄) → 한국어 소개 → 짧은 세로줄 → 01 02 03 + 진행 줄 → 출처
function HeroCaption({ scene, onScene }: { scene: number; onScene: (i: number) => void }) {
  return (
    <div className="space-y-5">
      <div>
        <p className="max-w-[16rem] font-display text-2xl leading-tight text-ink/80 md:text-3xl">{PLACE_TEXT.subtitle}</p>
        <p className="mt-2 max-w-xs break-keep text-sm text-muted">{PLACE_TEXT.description}</p>
      </div>
      <span aria-hidden="true" className="block h-8 w-px bg-ink/50" />
      <div className="flex items-center gap-5">
        {HOME_TEXT.heroIndex.map((label, i) => (
          <button
            key={label}
            type="button"
            onClick={() => onScene(i)}
            aria-pressed={scene === i}
            aria-label={HOME_TEXT.heroSlide(i + 1)}
            className={`eyebrow pb-1 transition-colors ${scene === i ? "border-b border-ink text-ink" : "text-muted hover:text-ink"}`}
          >
            {label}
          </button>
        ))}
        <span aria-hidden="true" className="relative h-px max-w-40 flex-1 bg-line">
          <span className="absolute inset-y-0 left-0 bg-ink transition-all" style={{ width: `${((scene + 1) / 3) * 100}%` }} />
        </span>
      </div>
      <p className="eyebrow text-muted">{PLACE_TEXT.sourceBadge}</p>
    </div>
  );
}
