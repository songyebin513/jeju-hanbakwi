// 첫 화면 머리: 아주 큰 코랄 영문 제목(FIND YOUR / JEJU, / FIND YOUR / VIBE 네 줄)이 오른쪽 큰 그림 위로 걸쳐 겹치는 비대칭 배치.
// "FIND YOUR JEJU," 는 산세리프 대문자, 마지막 단어(VIBE)만 기울인 세리프.
// 그림은 사진 대신 예전 첫 화면의 큰 오라(노랑 · 코랄 · 분홍 · 살구 · 하늘이 번지는 색 그림, globals.css 의 .aura-hero) 한 장입니다.
import { HOME_TEXT, PLACE_TEXT } from "@/lib/brand";

export function HomeHero() {
  // "FIND YOUR JEJU, FIND YOUR VIBE" → ["FIND YOUR JEJU,", "FIND YOUR VIBE"] → 각 줄의 마지막 단어는 다음 줄로 (항상 네 줄)
  const lines = PLACE_TEXT.title.split(/(?<=,)\s+/);

  return (
    <section className="relative pt-2 md:pt-6">
      {/* 오른쪽 큰 오라 그림 (글자 없는 장식) */}
      <div
        aria-hidden="true"
        className="relative -mr-5 ml-auto aspect-[4/5] w-[72%] overflow-hidden sm:aspect-[5/4] md:-mr-10 md:aspect-auto md:h-[min(56vw,56rem)] md:w-[66%]"
      >
        <div className="aura-hero absolute inset-0" />
        <span className="absolute bottom-[6%] right-[6%] font-serif text-6xl italic text-white/90 md:bottom-auto md:top-[16%] md:text-9xl">
          {HOME_TEXT.heroScript}
        </span>
      </div>

      {/* 왼쪽 칸: 그림 위로 걸치는 네 줄 제목 → 서브 카피 → 짧은 세로줄 → 출처 (넓은 화면은 그림 가장자리 옆에 짧은 세로줄) */}
      <div className="pointer-events-none absolute inset-y-0 left-0 z-10 flex flex-col md:w-[36%]">
        <h1
          style={{ letterSpacing: "0.02em" }}
          className="headline mt-6 font-display text-[15vw] font-medium uppercase text-primary sm:text-[11vw] md:mt-[3%] md:text-[min(10vw,11rem)]"
        >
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

        <div className="pointer-events-auto relative mt-auto hidden pb-2 md:block">
          <HeroCaption />
          {/* 그림 가장자리 옆의 짧은 세로줄 */}
          <span aria-hidden="true" className="absolute -top-4 right-0 h-24 w-px bg-ink/30" />
        </div>
      </div>

      {/* 좁은 화면: 그림 아래에 서브 카피 · 출처 */}
      <div className="mt-8 md:hidden">
        <HeroCaption />
      </div>
    </section>
  );
}

// 서브 카피(두 줄) → 한국어 소개 → 짧은 세로줄 → 출처
function HeroCaption() {
  return (
    <div className="space-y-5">
      <div>
        <p className="max-w-[16rem] font-display text-2xl leading-tight text-ink/80 md:max-w-[20rem] md:text-[min(2.5vw,2.8rem)]">{PLACE_TEXT.subtitle}</p>
        <p className="mt-2 max-w-xs break-keep text-sm text-muted">{PLACE_TEXT.description}</p>
      </div>
      <span aria-hidden="true" className="block h-8 w-px bg-ink/50" />
      <p className="eyebrow text-muted">{PLACE_TEXT.sourceBadge}</p>
    </div>
  );
}
