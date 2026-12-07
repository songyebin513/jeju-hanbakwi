// 가게 시트 머리에 넣는 "투명한 젤리" 종류별 그림 (SVG 한 장, 그림 파일 · 라이브러리 없이).
// 모양은 가게 카드 바깥에 보이는 아이콘(placeStyle.ts 의 소품샵 = 쇼핑백, 기념품샵 = 선물, 공방 = 팔레트, 전시 = 액자와 안내 기둥)과 같습니다.
// 젤리처럼 보이게 하는 방법: 굵은 선 + 안쪽 몸통은 옅고 투명하게 · 가장자리는 진하게(빛이 두껍게 지나감) · 위쪽 흰 반사 · 아래 그림자.
// 색은 globals.css 토큰(var(--color-…))만 쓰고, 그늘은 color-mix 로 토큰끼리 섞습니다 → 토큰을 바꾸면 그림 색도 따라 바뀝니다.
// 장식이라 화면 읽기 프로그램은 건너뜁니다(종류 이름은 옆 글자로 읽힘).
import { useId } from "react";
import type { PlaceCategory } from "@/lib/places";
import { EXHIBIT_SHAPE } from "./ExhibitIcon";

const c = (name: string) => `var(--color-${name})`;
// 두 토큰을 섞은 색 (그늘 · 밝은 면)
const mix = (a: string, b: string, aPercent: number) => `color-mix(in srgb, ${c(a)} ${aPercent}%, ${c(b)})`;

type Stop = [offset: string, color: string, opacity?: number];
const stops = (list: Stop[]) =>
  list.map(([offset, color, opacity = 1]) => <stop key={offset} offset={offset} style={{ stopColor: color, stopOpacity: opacity }} />);

// 아이콘의 모양: lucide 아이콘(24 × 24 칸)과 같은 선. body = 속이 차는 닫힌 모양, lines = 굵은 선으로만 그리는 모양, dots = 작은 점
type IconShape = { body: string[]; lines: string[]; dots?: [number, number][] };

const SHAPES: Record<PlaceCategory, { base: string; shape: IconShape }> = {
  // 쇼핑백
  소품샵: {
    base: "mood-tangerine",
    shape: {
      body: ["M3.4 5.467a2 2 0 0 0-.4 1.2V20a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6.667a2 2 0 0 0-.4-1.2l-2-2.667A2 2 0 0 0 17 2H7a2 2 0 0 0-1.6.8z"],
      lines: ["M16 10a4 4 0 0 1-8 0", "M3.103 6.034h17.794"],
    },
  },
  // 선물 상자
  기념품샵: {
    base: "mood-canola",
    shape: {
      body: ["M20 11v8a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2v-8", "M3 8a1 1 0 0 1 1-1h16a1 1 0 0 1 1 1v2a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1z"],
      lines: ["M12 7v14", "M7.5 7a1 1 0 0 1 0-5A4.8 8 0 0 1 12 7a4.8 8 0 0 1 4.5-5 1 1 0 0 1 0 5"],
    },
  },
  // 팔레트
  공방: {
    base: "mood-forest",
    shape: {
      body: ["M12 22a1 1 0 0 1 0-20 10 9 0 0 1 10 9 5 5 0 0 1-5 5h-2.25a1.75 1.75 0 0 0-1.4 2.8l.3.4a1.75 1.75 0 0 1-1.4 2.8z"],
      lines: [],
      dots: [[13.5, 6.5], [17.5, 10.5], [6.5, 12.5], [8.5, 7.5]],
    },
  },
  // 액자와 안내 기둥 · 줄 (ExhibitIcon.tsx 와 같은 모양)
  전시: { base: "mood-sea", shape: EXHIBIT_SHAPE },
};

function JellyIcon({ id, category }: { id: string; category: PlaceCategory }) {
  const { base, shape } = SHAPES[category];
  const edge = mix("primary-dark", base, 55);
  const glass = mix("primary", base, 20);
  const stroke = (color: string, width: number, opacity: number) => ({
    stroke: color,
    strokeOpacity: opacity,
    strokeWidth: width,
    fill: "none",
    strokeLinecap: "round" as const,
    strokeLinejoin: "round" as const,
  });
  return (
    <>
      <defs>
        <filter id={`${id}-soft`} x="-50%" y="-50%" width="200%" height="200%">
          <feGaussianBlur stdDeviation="2" />
        </filter>
        <filter id={`${id}-blur`} x="-50%" y="-50%" width="200%" height="200%">
          <feGaussianBlur stdDeviation="0.35" />
        </filter>
        {/* 몸통: 가운데 투명 → 가장자리 색 */}
        <radialGradient id={`${id}-body`} cx="0.45" cy="0.4" r="0.7" fx="0.35" fy="0.3">
          {stops([
            ["0", c("surface"), 0.55],
            ["0.6", c(base), 0.5],
            ["1", mix("primary", base, 30), 0.8],
          ])}
        </radialGradient>
        <g id={`${id}-lines`}>
          {shape.lines.map((d) => (
            <path key={d} d={d} />
          ))}
          {shape.body.map((d) => (
            <path key={`o-${d}`} d={d} />
          ))}
        </g>
      </defs>

      {/* 바닥 그림자 */}
      <ellipse cx="80" cy="150" rx="40" ry="5" filter={`url(#${id}-soft)`} style={{ fill: c("ink"), opacity: 0.14 }} />

      <g transform="translate(14 8) scale(5.5)">
        {/* 속이 찬 투명한 몸통 */}
        {shape.body.map((d) => (
          <path key={`b-${d}`} d={d} style={{ fill: `url(#${id}-body)` }} />
        ))}
        {/* 굵은 젤리 선: 진한 테두리 → 투명한 몸 → 흐린 흰 빛 → 위쪽 반사 */}
        <use href={`#${id}-lines`} style={stroke(edge, 2.7, 0.75)} />
        <use href={`#${id}-lines`} style={stroke(glass, 2, 0.7)} />
        <use href={`#${id}-lines`} style={stroke(c("surface"), 0.9, 0.3)} filter={`url(#${id}-blur)`} />
        <use href={`#${id}-lines`} transform="translate(-0.35 -0.45)" style={stroke(c("surface"), 0.3, 0.85)} />
        {/* 팔레트의 물감 방울: 작은 젤리 공 */}
        {shape.dots?.map(([x, y]) => (
          <g key={`${x}-${y}`}>
            <circle cx={x} cy={y} r={1.3} style={{ fill: mix("primary", base, 70), fillOpacity: 0.9, stroke: edge, strokeOpacity: 0.6, strokeWidth: 0.25 }} />
            <circle cx={x - 0.4} cy={y - 0.45} r={0.35} style={{ fill: c("surface"), opacity: 0.9 }} />
          </g>
        ))}
      </g>
    </>
  );
}

const CATEGORIES = Object.keys(SHAPES) as PlaceCategory[];

export function PlaceArt({ category, className }: { category: string; className?: string }) {
  // 한 화면에 그림이 여러 장 있어도 그라데이션 · 모양 이름이 겹치지 않게 고유 id 를 씁니다
  // (React 판마다 useId 에 ":" · "«" 같은 글자가 섞여 url(#…) 이 깨질 수 있어 영문 · 숫자만 남깁니다)
  const id = `art${useId().replace(/[^a-zA-Z0-9_-]/g, "")}`;
  const known = CATEGORIES.includes(category as PlaceCategory) ? (category as PlaceCategory) : "소품샵"; // 모르는 종류가 와도 화면이 죽지 않게
  return (
    <svg viewBox="0 0 160 160" className={className} aria-hidden="true" focusable="false">
      <JellyIcon id={id} category={known} />
    </svg>
  );
}
