"use client";

// 지역 칩 아래 "제주 지역 지도" (개략도): 섬 그림 위 13개 지역 자리에 가게 수 동그라미 + 이름표.
// 가게 주소를 좌표로 바꾸지 않고, 지역(읍·면)마다 센 수를 보여 줍니다. 지역을 누르면 지역 칩과 같이 그 지역으로 거르고,
// 고른 지역을 다시 누르면 "전체 지역"으로 돌아갑니다. 지도 라이브러리 · 키 없이 SVG 하나로 그립니다.
import { AlertCircle } from "lucide-react";
import { AREA_SPOTS, bubbleSize, HALLASAN, ISLAND_PATH, MAP_HEIGHT, MAP_WIDTH, spotPercent } from "@/lib/areaMap";
import { PLACE_TEXT } from "@/lib/brand";
import { useAreaCounts } from "@/hooks/useAreaCounts";

type Props = { category: string; q: string; area: string; onSelect: (area: string) => void };

export function PlaceAreaMap({ category, q, area, onSelect }: Props) {
  const map = useAreaCounts(category, q);
  const countOf = new Map(map.counts.map((c) => [c.area, c.count]));
  const max = Math.max(0, ...map.counts.map((c) => c.count));
  const ready = map.status === "ready";

  return (
    <section className="space-y-2" aria-label={PLACE_TEXT.areaMapTitle}>
      <p className="text-xs font-medium text-muted">{PLACE_TEXT.areaMapTitle}</p>

      <div
        className="relative w-full overflow-hidden rounded-hero border border-line map-sea"
        style={{ aspectRatio: `${MAP_WIDTH} / ${MAP_HEIGHT}` }}
      >
        {/* 섬 그림: 장식이라 화면 읽기 프로그램은 건너뜁니다 (지역은 아래 버튼으로 읽힘) */}
        <svg viewBox={`0 0 ${MAP_WIDTH} ${MAP_HEIGHT}`} className="absolute inset-0 h-full w-full" aria-hidden="true">
          {/* 섬: 번진 코랄 빛 위에, 가운데는 코랄 · 가장자리는 살구로 옅어지는 그라데이션 (색은 토큰만) */}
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
          <path
            d={ISLAND_PATH}
            fill="url(#island-fill)"
            className="stroke-mood-forest-ink/40"
            strokeWidth={1.5}
            strokeLinejoin="round"
          />
          <path
            d={`M${HALLASAN.x - 22},${HALLASAN.y + 12} L${HALLASAN.x},${HALLASAN.y - 14} L${HALLASAN.x + 22},${HALLASAN.y + 12} Z`}
            className="fill-mood-forest-ink/25"
          />
          <text x={HALLASAN.x} y={HALLASAN.y + 34} textAnchor="middle" className="fill-mood-forest-ink font-serif italic" fontSize={20}>
            Hallasan
          </text>
        </svg>

        {/* 지역 버튼: 그림 위의 비율(%) 자리에 HTML 로 얹어, 좁은 화면에서도 글자가 읽힐 크기를 지킵니다 */}
        {AREA_SPOTS.map((spot) => {
          const count = countOf.get(spot.area) ?? 0;
          const active = area === spot.area;
          const { left, top } = spotPercent(spot.lat, spot.lng);
          const size = ready ? bubbleSize(count, max) : 14;
          return (
            <button
              key={spot.area}
              type="button"
              aria-pressed={active}
              aria-label={PLACE_TEXT.areaMapLabel(spot.short, count, active)}
              onClick={() => onSelect(active ? "전체 지역" : spot.area)}
              disabled={!ready}
              className="group absolute flex -translate-x-1/2 -translate-y-1/2 scale-[0.8] flex-col items-center disabled:cursor-wait sm:scale-100"
              style={{ left: `${left}%`, top: `${top}%` }}
            >
              {/* 우도 섬: 동그라미만 감싸게 작게 깔아(이름표는 아래), 화면 크기가 달라져도 숫자와 섬이 항상 같은 자리에 겹칩니다 */}
              {spot.island && (
                <span
                  aria-hidden="true"
                  className="absolute left-1/2 rounded-full border border-mood-forest-ink/40 bg-mood-forest/80"
                  style={{ width: size + 14, height: size + 14, top: size / 2, transform: "translate(-50%, -50%)" }}
                />
              )}
              <span
                aria-hidden="true"
                className={`relative flex items-center justify-center rounded-full border-2 border-surface text-[10px] font-black shadow transition-all sm:text-xs ${
                  active ? "bg-sticker text-sticker-ink" : count > 0 ? "bg-primary text-sand group-hover:bg-primary-dark" : "bg-surface/80 text-muted"
                }`}
                style={{ width: size, height: size }}
              >
                {ready && count > 0 ? count : ""}
              </span>
              <span
                aria-hidden="true"
                className={`relative mt-0.5 whitespace-nowrap rounded-sm px-1 text-[10px] font-bold leading-4 sm:text-xs ${
                  active ? "bg-sticker text-sticker-ink" : "bg-surface/85 text-ink"
                }`}
              >
                {spot.short}
              </span>
            </button>
          );
        })}

        {map.status === "error" && (
          <div role="alert" className="absolute inset-x-3 bottom-3 flex items-center justify-between gap-2 rounded-card bg-surface/95 px-3 py-2 text-xs shadow">
            <span className="flex items-center gap-1.5">
              <AlertCircle size={14} className="shrink-0 text-primary" aria-hidden="true" />
              {PLACE_TEXT.areaMapError}
            </span>
            <button type="button" onClick={map.retry} className="shrink-0 font-semibold text-primary underline">
              {PLACE_TEXT.retry}
            </button>
          </div>
        )}
      </div>

      <p className="break-keep text-xs text-muted">{PLACE_TEXT.areaMapNote}</p>
    </section>
  );
}
