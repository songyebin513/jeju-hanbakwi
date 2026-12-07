// CURATED PICKS: 종류마다 분위기 요약이 있는 실제 가게를 골라 편집숍 룩북처럼 보여 줍니다(고르는 규칙은 lib/places.ts pickCurated).
// 넓은 화면은 크기와 높이가 다른 칸을 엇갈려 놓고, 좁은 화면은 두 칸으로 엇갈려 놓습니다. 누르면 가게 시트가 열립니다.
import Image from "next/image";
import { AlertCircle, ArrowUpRight, Loader2 } from "lucide-react";
import { PLACE_STYLE } from "@/components/place/placeStyle";
import { HOME_TEXT, PLACE_TEXT } from "@/lib/brand";
import type { Place } from "@/lib/places";

type Props = {
  status: "loading" | "error" | "ready";
  picks: Place[];
  onOpen: (place: Place) => void;
  onRetry: () => void;
};

// 칸 크기 · 내려 놓기 (넓은 화면 12칸 격자 기준). 6곳을 넘으면 처음부터 되풀이
const LAYOUT = [
  "md:col-span-5",
  "md:col-span-4 md:mt-24",
  "md:col-span-3 md:mt-10",
  "md:col-span-3",
  "md:col-span-5 md:mt-16",
  "md:col-span-4 md:-mt-8",
];
// 좁은 화면은 모두 3:4, 넓은 화면은 칸마다 다르게
const RATIO = ["md:aspect-[5/4]", "md:aspect-[4/5]", "md:aspect-[3/4]", "md:aspect-[3/4]", "md:aspect-[3/2]", "md:aspect-square"];

export function CuratedPicks({ status, picks, onOpen, onRetry }: Props) {
  return (
    <section id="curated" aria-labelledby="curated-title" className="scroll-mt-6 space-y-10">
      <div className="grid gap-4 border-t border-ink pt-6 md:grid-cols-[1fr_1fr]">
        <h2 id="curated-title" className="headline font-display text-5xl font-medium uppercase md:text-7xl">
          {HOME_TEXT.curatedTitle.split(" ")[0]}{" "}
          <span className="font-serif font-normal italic normal-case text-primary">{HOME_TEXT.curatedTitle.split(" ")[1].toLowerCase()}</span>
        </h2>
        <div className="space-y-2 self-end md:justify-self-end md:text-right">
          <p className="break-keep text-sm">{HOME_TEXT.curatedLead}</p>
          <p className="break-keep text-xs text-muted">{HOME_TEXT.curatedNote}</p>
        </div>
      </div>

      {status === "loading" ? (
        <p role="status" className="flex items-center justify-center gap-2 py-16 text-muted">
          <Loader2 className="animate-spin" size={18} aria-hidden="true" />
          {PLACE_TEXT.loading}
        </p>
      ) : status === "error" ? (
        <div role="alert" className="flex flex-wrap items-center justify-between gap-3 border-y border-line py-6 text-sm">
          <span className="flex items-center gap-2">
            <AlertCircle size={16} className="text-primary" aria-hidden="true" />
            {HOME_TEXT.curatedError}
          </span>
          <button type="button" onClick={onRetry} className="border border-ink px-4 py-2 text-xs font-semibold hover:bg-ink hover:text-sand">
            {PLACE_TEXT.retry}
          </button>
        </div>
      ) : picks.length === 0 ? (
        <p className="border-y border-line py-6 text-sm text-muted">{PLACE_TEXT.emptyTitle}</p>
      ) : (
        <ol className="grid grid-cols-2 gap-x-4 gap-y-10 md:grid-cols-12 md:gap-x-8 md:gap-y-16">
          {picks.map((place, i) => {
            const style = PLACE_STYLE[place.category] ?? PLACE_STYLE.소품샵;
            const Icon = style.icon;
            return (
              <li key={place.id} className={`${LAYOUT[i % LAYOUT.length]} ${i % 2 === 1 ? "mt-10 md:mt-0" : ""}`}>
                <button type="button" onClick={() => onOpen(place)} className="group block w-full text-left">
                  <div className={`aura relative aspect-[3/4] overflow-hidden ${RATIO[i % RATIO.length]} ${style.panel} ${style.ink}`}>
                    {place.photo ? (
                      <Image
                        src={place.photo.src}
                        alt={place.photo.alt}
                        fill
                        sizes="(min-width: 768px) 40vw, 50vw"
                        className="object-cover transition-transform duration-700 group-hover:scale-[1.03]"
                      />
                    ) : (
                      // 사진이 없으면 한 줄 소개를 잡지 표지처럼 크게 (장식이 아니라 내용이라 읽히게 둠)
                      <span className="absolute inset-0 flex flex-col justify-between p-3 pb-10 md:p-6">
                        <span aria-hidden="true" className="font-serif text-base italic opacity-60 md:text-2xl">{style.word}</span>
                        <span className="line-clamp-4 break-keep font-serif text-base leading-snug md:text-3xl md:leading-tight">“{place.details?.one_liner}”</span>
                        <Icon aria-hidden="true" size={28} strokeWidth={1} className="hidden self-end opacity-60 md:block" />
                      </span>
                    )}
                    <span className="eyebrow absolute bottom-3 left-4 bg-sand/80 px-1.5 py-0.5 text-ink md:bottom-5 md:left-6">
                      {String(i + 1).padStart(2, "0")}
                    </span>
                  </div>
                  {place.photo && (
                    <p className="mt-1 text-[10px] text-muted">
                      {PLACE_TEXT.photoCredit}: {place.photo.credit} · {place.photo.license}
                    </p>
                  )}
                  <p className="eyebrow mt-3 text-muted">
                    {place.category} — {place.area}
                  </p>
                  <h3 className="mt-1 flex items-start justify-between gap-2 break-keep text-lg font-bold leading-snug group-hover:text-primary md:text-xl">
                    {place.name}
                    <ArrowUpRight size={18} strokeWidth={1.25} className="mt-1 shrink-0" aria-hidden="true" />
                  </h3>
                  {place.photo && <p className="mt-1 line-clamp-2 break-keep text-sm text-muted">{place.details?.one_liner}</p>}
                </button>
              </li>
            );
          })}
        </ol>
      )}
    </section>
  );
}
