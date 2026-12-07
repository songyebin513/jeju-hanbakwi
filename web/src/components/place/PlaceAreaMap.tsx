"use client";

// JEJU MAP "제주 지역 지도" (개략도): 섬 그림 위 13개 지역 자리에 가게 수 + 이름이 든 동그라미.
// 가게 주소를 좌표로 바꾸지 않고, 지역(읍·면)마다 센 수를 보여 줍니다. 지역을 누르면 지역 칩과 같이 그 지역으로 거르고,
// 고른 지역을 다시 누르면 "전체 지역"으로 돌아갑니다. 지도 라이브러리 · 키 없이 SVG 하나로 그립니다.
import { AlertCircle } from "lucide-react";
import { AREA_SPOTS, bubbleSize, HALLASAN, ISLAND_PATH, MAP_HEIGHT, MAP_WIDTH, spotPercent } from "@/lib/areaMap";
import { HOME_TEXT, PLACE_TEXT } from "@/lib/brand";
import { PLACE_AREAS } from "@/lib/places";
import { useAreaCounts } from "@/hooks/useAreaCounts";

type Props = { category: string; q: string; area: string; onSelect: (area: string) => void };

export function PlaceAreaMap({ category, q, area, onSelect }: Props) {
  const map = useAreaCounts(category, q);
  const countOf = new Map(map.counts.map((c) => [c.area, c.count]));
  const max = Math.max(0, ...map.counts.map((c) => c.count));
  const ready = map.status === "ready";

  const activeSpot = AREA_SPOTS.find((spot) => spot.area === area);

  return (
    <section
      id="map"
      aria-labelledby="map-title"
      className="grid scroll-mt-6 gap-6 md:grid-cols-[minmax(0,1fr)_minmax(0,2.4fr)] md:items-center md:gap-10"
    >
      {/* 왼쪽: 큰 제목 · 한 줄 · 고른 지역 */}
      <div className="space-y-4">
        <h2 id="map-title" className="headline font-display text-5xl font-medium uppercase md:text-7xl">
          {HOME_TEXT.mapTitle.split(" ").map((word) => (
            <span key={word} className="block">{word}</span>
          ))}
        </h2>
        <p className="font-display text-lg leading-snug">{HOME_TEXT.mapLead}</p>
        <span aria-hidden="true" className="block h-px w-12 bg-ink" />
        <p className="eyebrow text-muted">{PLACE_TEXT.areaMapTitle}</p>
        <p aria-live="polite" className="text-sm">
          {activeSpot ? (
            <button type="button" onClick={() => onSelect("전체 지역")} className="border-b border-primary text-primary">
              {activeSpot.area} ✕
            </button>
          ) : (
            <span className="text-muted">{PLACE_AREAS[0]}</span>
          )}
        </p>
        <p className="break-keep text-xs text-muted">{PLACE_TEXT.areaMapNote}</p>
      </div>

      <div className="relative -mx-5 overflow-hidden map-sea md:mx-0" style={{ aspectRatio: `${MAP_WIDTH} / ${MAP_HEIGHT}` }}>
        {/* 섬 그림: 장식이라 화면 읽기 프로그램은 건너뜁니다 (지역은 아래 버튼으로 읽힘) */}
        <svg viewBox={`0 0 ${MAP_WIDTH} ${MAP_HEIGHT}`} className="absolute inset-0 h-full w-full" aria-hidden="true">
          {/* 섬: 번진 오렌지 빛 위에, 가운데는 오렌지 · 가장자리는 살구로 옅어지는 그라데이션 (색은 토큰만) */}
          <defs>
            <radialGradient id="island-fill" cx="50%" cy="52%" r="62%">
              <stop offset="0%" style={{ stopColor: "var(--color-mood-forest)" }} />
              <stop offset="100%" style={{ stopColor: "var(--color-mood-stone)" }} />
            </radialGradient>
            <filter id="island-glow" x="-20%" y="-20%" width="140%" height="140%">
              <feGaussianBlur stdDeviation="16" />
            </filter>
          </defs>
          <path d={ISLAND_PATH} filter="url(#island-glow)" className="fill-mood-forest" opacity={0.55} />
          <path d={ISLAND_PATH} fill="url(#island-fill)" className="stroke-mood-forest-ink/40" strokeWidth={1.5} strokeLinejoin="round" />
          <path
            d={`M${HALLASAN.x - 18},${HALLASAN.y + 10} L${HALLASAN.x},${HALLASAN.y - 12} L${HALLASAN.x + 18},${HALLASAN.y + 10}`}
            className="fill-none stroke-ink/40"
            strokeWidth={1.2}
          />
          <text x={HALLASAN.x} y={HALLASAN.y + 32} textAnchor="middle" className="fill-ink/50 font-serif italic" fontSize={20}>
            Hallasan
          </text>
          {/* 북쪽 표시 (오른쪽 아래 바다: 우도와 겹치지 않게) */}
          <g transform={`translate(${MAP_WIDTH - 44}, ${MAP_HEIGHT - 44})`} className="stroke-ink/50" fill="none" strokeWidth={1}>
            <circle r={22} />
            <path d="M0,-12 L6,10 L0,5 L-6,10 Z" />
          </g>
          <text x={MAP_WIDTH - 44} y={MAP_HEIGHT - 74} textAnchor="middle" className="fill-ink/50" fontSize={11}>
            N
          </text>
        </svg>

        {/* 지역 버튼: 그림 위의 비율(%) 자리에 HTML 로 얹어, 좁은 화면에서도 글자가 읽힐 크기를 지킵니다 */}
        {AREA_SPOTS.map((spot) => {
          const count = countOf.get(spot.area) ?? 0;
          const active = area === spot.area;
          const { left, top } = spotPercent(spot.lat, spot.lng);
          const size = ready ? bubbleSize(count, max, 44, 66) : 44;
          return (
            <button
              key={spot.area}
              type="button"
              aria-pressed={active}
              aria-label={PLACE_TEXT.areaMapLabel(spot.short, count, active)}
              onClick={() => onSelect(active ? "전체 지역" : spot.area)}
              disabled={!ready}
              className="group absolute -translate-x-1/2 -translate-y-1/2 scale-[0.78] disabled:cursor-wait sm:scale-90 lg:scale-100"
              style={{ left: `${left}%`, top: `${top}%` }}
            >
              {/* 우도 섬: 동그라미 뒤에 작은 섬을 깔아, 화면 크기가 달라져도 숫자와 섬이 항상 같은 자리에 겹칩니다 */}
              {spot.island && (
                <span
                  aria-hidden="true"
                  className="absolute left-1/2 top-1/2 -translate-x-1/2 -translate-y-1/2 rounded-full border border-mood-forest-ink/40 bg-mood-forest/80"
                  style={{ width: size + 18, height: size + 18 }}
                />
              )}
              <span
                aria-hidden="true"
                className={`relative flex flex-col items-center justify-center rounded-[50%_50%_46%_46%/54%_54%_46%_46%] border leading-none shadow-[0_1px_8px_rgba(23,23,23,0.06)] transition-colors ${
                  active
                    ? "border-surface bg-primary text-sand"
                    : count > 0
                      ? "border-citrus-dark bg-citrus text-white group-hover:bg-citrus-dark"
                      : "border-surface bg-surface/80 text-muted"
                }`}
                style={{ width: size, height: size }}
              >
                {/* 귤 꼭지와 잎 */}
                <span className="absolute -top-1.5 left-1/2 h-2 w-[3px] -translate-x-1/2 rounded-sm bg-leaf" />
                <span className="absolute -top-2 left-1/2 ml-[2px] h-[7px] w-3 -rotate-12 rounded-[100%_0_100%_0] bg-leaf" />
                <span className="font-display text-base font-medium">{ready ? count : "·"}</span>
                <span className="mt-0.5 whitespace-nowrap text-[10px] font-semibold">{spot.short}</span>
              </span>
            </button>
          );
        })}

        {map.status === "error" && (
          <div role="alert" className="absolute inset-x-3 bottom-3 flex items-center justify-between gap-2 border border-line bg-surface/95 px-3 py-2 text-xs">
            <span className="flex items-center gap-1.5">
              <AlertCircle size={14} className="shrink-0 text-primary" aria-hidden="true" />
              {PLACE_TEXT.areaMapError}
            </span>
            <button type="button" onClick={map.retry} className="shrink-0 font-semibold underline">
              {PLACE_TEXT.retry}
            </button>
          </div>
        )}
      </div>
    </section>
  );
}
