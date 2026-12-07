"use client";

// 첫 화면 머리: 아주 큰 코랄 영문 제목이 오른쪽 큰 풍경 그림 위로 걸쳐 겹치는 비대칭 배치.
// "FIND YOUR JEJU," 는 산세리프 대문자, 마지막 단어(VIBE)만 기울인 세리프. 그림은 01 · 02 · 03 을 눌러 바꿉니다.
import { useState } from "react";
import { HOME_TEXT, PLACE_TEXT } from "@/lib/brand";
import { HeroArt } from "./HeroArt";

export function HomeHero() {
  const [scene, setScene] = useState(0);
  // "FIND YOUR JEJU, FIND YOUR VIBE" → ["FIND YOUR JEJU,", "FIND YOUR VIBE"]. 각 줄의 마지막 단어는 좁은 화면에서 다음 줄로
  const lines = PLACE_TEXT.title.split(/(?<=,)\s+/);

  return (
    <section className="relative pt-2 md:pt-6">
      {/* 오른쪽 큰 그림 */}
      <div className="relative -mr-5 ml-auto aspect-[4/5] w-[78%] md:-mr-10 overflow-hidden sm:aspect-[5/4] md:aspect-auto md:h-[min(46rem,82vh)] md:w-[60%]">
        <HeroArt scene={scene} className="absolute inset-0 h-full w-full" />
        <span aria-hidden="true" className="absolute bottom-[6%] right-[6%] font-serif text-6xl italic text-white/85 md:bottom-auto md:top-[14%] md:text-9xl">
          {HOME_TEXT.heroScript}
        </span>
      </div>

      {/* 그림 위로 걸치는 제목 */}
      <h1 className="headline pointer-events-none absolute left-0 top-6 z-10 font-display text-[15vw] font-medium uppercase text-primary sm:text-[11vw] md:top-[9%] md:text-[min(8.6vw,9rem)]">
        {lines.map((line, i) => {
          const words = line.split(" ");
          const last = words.pop();
          const isLast = i === lines.length - 1;
          return (
            <span key={line} className="block">
              {words.join(" ")} <br className="md:hidden" />
              {isLast ? <span className="pr-[0.08em] font-serif font-normal italic tracking-normal">{last}</span> : last}
            </span>
          );
        })}
      </h1>

      {/* 그림 아래 왼쪽: 서브 카피 · 출처 · 그림 번호 */}
      <div className="mt-8 grid gap-6 md:absolute md:bottom-0 md:left-0 md:mt-0 md:w-[36%]">
        <div className="border-l border-ink pl-4">
          <p className="font-display text-xl leading-tight md:text-2xl">{PLACE_TEXT.subtitle}</p>
          <p className="mt-2 break-keep text-sm text-muted">{PLACE_TEXT.description}</p>
        </div>
        <div className="flex items-center gap-5">
          {HOME_TEXT.heroIndex.map((label, i) => (
            <button
              key={label}
              type="button"
              onClick={() => setScene(i)}
              aria-pressed={scene === i}
              aria-label={HOME_TEXT.heroSlide(i + 1)}
              className={`eyebrow pb-1 transition-colors ${scene === i ? "border-b border-ink text-ink" : "text-muted hover:text-ink"}`}
            >
              {label}
            </button>
          ))}
          <span aria-hidden="true" className="relative h-px flex-1 bg-line">
            <span className="absolute inset-y-0 left-0 bg-ink transition-all" style={{ width: `${((scene + 1) / 3) * 100}%` }} />
          </span>
        </div>
        <p className="eyebrow text-muted">{PLACE_TEXT.sourceBadge}</p>
      </div>
    </section>
  );
}
