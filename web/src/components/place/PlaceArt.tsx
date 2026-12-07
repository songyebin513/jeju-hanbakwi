// 가게 시트 머리에 넣는 "투명하고 맑은 젤리" 종류별 그림 (SVG 한 장, 그림 파일 · 라이브러리 없이).
// 모양은 가게 카드 바깥에 보이는 아이콘(placeStyle.ts 의 소품샵 = 쇼핑백, 기념품샵 = 선물, 공방 = 팔레트, 전시 = 액자와 안내 기둥)과 같습니다.
// 맑은 젤리처럼 보이게 하는 방법: 가운데는 옅고 투명하게 · 가장자리는 깊고 진한 보석색 · 안쪽에 번지는 밝은 빛 · 위쪽의 크고 작은 흰 반짝임.
// 색은 사이트 색과 달리 통통 튀는 보석색(globals.css 의 jelly-* 토큰)이고, 깊은 색 · 밝은 색은 color-mix 로 토큰에서 만듭니다.
// 장식이라 화면 읽기 프로그램은 건너뜁니다(종류 이름은 옆 글자로 읽힘).
import { useId } from "react";
import type { PlaceCategory } from "@/lib/places";
import { EXHIBIT_SHAPE } from "./ExhibitIcon";

const c = (name: string) => `var(--color-${name})`;
// 토큰을 검정 · 흰색과 섞은 색 (깊은 가장자리 · 밝은 속빛)
const deepOf = (token: string) => `color-mix(in srgb, ${c(token)} 68%, black)`;
const lightOf = (token: string, whitePercent: number) => `color-mix(in srgb, ${c(token)} ${100 - whitePercent}%, white)`;

type Stop = [offset: string, color: string, opacity?: number];
const stops = (list: Stop[]) =>
  list.map(([offset, color, opacity = 1]) => <stop key={offset} offset={offset} style={{ stopColor: color, stopOpacity: opacity }} />);

// 아이콘의 모양: lucide 아이콘(24 × 24 칸)과 같은 선. body = 속이 차는 닫힌 모양, lines = 굵은 선으로만 그리는 모양, dots = 물감 방울
// specks = 흰 반짝임 [x, y, 가로, 세로, 기울기]
type IconShape = { body: string[]; lines: string[]; dots?: [number, number][]; specks: [number, number, number, number, number][] };

const SHAPES: Record<PlaceCategory, { token: string; shape: IconShape }> = {
  // 쇼핑백
  소품샵: {
    token: "jelly-pink",
    shape: {
      body: ["M3.4 5.467a2 2 0 0 0-.4 1.2V20a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6.667a2 2 0 0 0-.4-1.2l-2-2.667A2 2 0 0 0 17 2H7a2 2 0 0 0-1.6.8z"],
      lines: ["M16 10a4 4 0 0 1-8 0", "M3.103 6.034h17.794"],
      specks: [[6.2, 4.4, 1.7, 0.6, -25], [18, 10, 0.55, 0.55, 0], [5.6, 14, 0.5, 1.6, 0]],
    },
  },
  // 선물 상자
  기념품샵: {
    token: "jelly-violet",
    shape: {
      body: ["M20 11v8a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2v-8", "M3 8a1 1 0 0 1 1-1h16a1 1 0 0 1 1 1v2a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1z"],
      lines: ["M12 7v14", "M7.5 7a1 1 0 0 1 0-5A4.8 8 0 0 1 12 7a4.8 8 0 0 1 4.5-5 1 1 0 0 1 0 5"],
      specks: [[6, 8.4, 1.7, 0.55, -8], [8.6, 3.2, 1, 0.5, -45], [5.6, 16, 0.5, 1.8, 0]],
    },
  },
  // 팔레트
  공방: {
    token: "jelly-emerald",
    shape: {
      body: ["M12 22a1 1 0 0 1 0-20 10 9 0 0 1 10 9 5 5 0 0 1-5 5h-2.25a1.75 1.75 0 0 0-1.4 2.8l.3.4a1.75 1.75 0 0 1-1.4 2.8z"],
      lines: [],
      dots: [[13.5, 6.5], [17.5, 10.5], [6.5, 12.5], [8.5, 7.5]],
      specks: [[6.6, 5.8, 2.4, 0.85, -40], [19.6, 12.8, 0.6, 0.6, 0], [10, 20, 0.5, 0.5, 0]],
    },
  },
  // 액자와 안내 기둥 · 줄 (ExhibitIcon.tsx 와 같은 모양)
  전시: {
    token: "jelly-coral",
    shape: { ...EXHIBIT_SHAPE, specks: [[6, 4, 2.2, 0.8, -12], [5.9, 19.2, 0.5, 1, 0], [17.9, 19.2, 0.5, 1, 0]] },
  },
};

function JellyIcon({ id, category }: { id: string; category: PlaceCategory }) {
  const { token, shape } = SHAPES[category];
  const deep = deepOf(token);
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
          <feGaussianBlur stdDeviation="2.2" />
        </filter>
        <filter id={`${id}-blur`} x="-50%" y="-50%" width="200%" height="200%">
          <feGaussianBlur stdDeviation="0.3" />
        </filter>
        {/* 몸통: 가운데는 맑게 비치고, 가장자리로 갈수록 깊은 보석색 */}
        <radialGradient id={`${id}-body`} cx="0.5" cy="0.45" r="0.62" fx="0.4" fy="0.32">
          {stops([
            ["0", "white", 0.7],
            ["0.45", lightOf(token, 55), 0.62],
            ["0.8", c(token), 0.82],
            ["1", deep, 1],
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

      {/* 바닥에 비치는 물든 그림자 */}
      <ellipse cx="80" cy="150" rx="42" ry="5.5" filter={`url(#${id}-soft)`} style={{ fill: deep, opacity: 0.3 }} />

      <g transform="translate(14 8) scale(5.5)">
        {/* 속이 찬 맑은 몸통 */}
        {shape.body.map((d) => (
          <path key={`b-${d}`} d={d} style={{ fill: `url(#${id}-body)` }} />
        ))}
        {/* 통통한 젤리 선: 깊은 테두리 → 맑은 보석색 → 안쪽으로 번지는 밝은 빛 → 흐린 흰 빛 → 위쪽 얇은 반사 */}
        <use href={`#${id}-lines`} style={stroke(deep, 3, 0.9)} />
        <use href={`#${id}-lines`} style={stroke(c(token), 2.3, 0.88)} />
        <use href={`#${id}-lines`} style={stroke(lightOf(token, 60), 1.1, 0.75)} filter={`url(#${id}-blur)`} />
        <use href={`#${id}-lines`} transform="translate(-0.25 -0.4)" style={stroke("white", 0.9, 0.35)} filter={`url(#${id}-blur)`} />
        <use href={`#${id}-lines`} transform="translate(-0.45 -0.7)" style={stroke("white", 0.28, 0.95)} />
        {/* 팔레트의 물감 방울: 맑은 구슬 */}
        {shape.dots?.map(([x, y]) => (
          <g key={`${x}-${y}`}>
            <circle cx={x} cy={y} r={1.55} style={{ fill: lightOf(token, 50), fillOpacity: 0.9, stroke: deep, strokeOpacity: 0.7, strokeWidth: 0.3 }} />
            <circle cx={x - 0.45} cy={y - 0.5} r={0.42} style={{ fill: "white", opacity: 0.95 }} />
          </g>
        ))}
        {/* 흰 반짝임 */}
        {shape.specks.map(([x, y, rx, ry, rot]) => (
          <ellipse key={`${x}-${y}`} cx={x} cy={y} rx={rx} ry={ry} transform={`rotate(${rot} ${x} ${y})`} style={{ fill: "white", opacity: 0.92 }} />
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
