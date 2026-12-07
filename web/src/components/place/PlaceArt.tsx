// 가게 시트 머리에 넣는 "투명한 비눗방울 유리" 종류별 그림 (SVG 한 장, 그림 파일 · 라이브러리 없이).
// 모양은 가게 카드 바깥에 보이는 아이콘(placeStyle.ts 의 소품샵 = 쇼핑백, 기념품샵 = 선물, 공방 = 팔레트, 전시 = 액자와 안내 기둥)과 같습니다.
// 비눗방울 유리처럼 보이게 하는 방법: 거의 투명한 몸통 · 가장자리에 얇고 밝은 테두리 · 분홍 → 보라 → 하늘 → 살구로 흐르는 무지갯빛 막 · 크고 작은 흰 유리 반사.
// 색은 사이트 색과 달리 맑은 파스텔(globals.css 의 jelly-* 토큰)이고, 가장자리 색 · 속빛은 color-mix 로 토큰에서 만듭니다.
// 장식이라 화면 읽기 프로그램은 건너뜁니다(종류 이름은 옆 글자로 읽힘).
import { useId } from "react";
import type { PlaceCategory } from "@/lib/places";
import { EXHIBIT_SHAPE } from "./ExhibitIcon";

const c = (name: string) => `var(--color-${name})`;
// 토큰을 검정 · 흰색과 섞은 색 (깊은 가장자리 · 밝은 속빛)
const deepOf = (token: string) => `color-mix(in srgb, ${c(token)} 80%, black)`;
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
    token: "jelly-lavender",
    shape: {
      body: ["M20 11v8a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2v-8", "M3 8a1 1 0 0 1 1-1h16a1 1 0 0 1 1 1v2a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1z"],
      lines: ["M12 7v14", "M7.5 7a1 1 0 0 1 0-5A4.8 8 0 0 1 12 7a4.8 8 0 0 1 4.5-5 1 1 0 0 1 0 5"],
      specks: [[6, 8.4, 1.7, 0.55, -8], [8.6, 3.2, 1, 0.5, -45], [5.6, 16, 0.5, 1.8, 0]],
    },
  },
  // 팔레트
  공방: {
    token: "jelly-aqua",
    shape: {
      body: ["M12 22a1 1 0 0 1 0-20 10 9 0 0 1 10 9 5 5 0 0 1-5 5h-2.25a1.75 1.75 0 0 0-1.4 2.8l.3.4a1.75 1.75 0 0 1-1.4 2.8z"],
      lines: [],
      dots: [[13.5, 6.5], [17.5, 10.5], [6.5, 12.5], [8.5, 7.5]],
      specks: [[6.6, 5.8, 2.4, 0.85, -40], [19.6, 12.8, 0.6, 0.6, 0], [10, 20, 0.5, 0.5, 0]],
    },
  },
  // 액자와 안내 기둥 · 줄 (ExhibitIcon.tsx 와 같은 모양)
  전시: {
    token: "jelly-rose",
    shape: { ...EXHIBIT_SHAPE, specks: [[6, 4, 2.2, 0.8, -12], [5.9, 19.2, 0.5, 1, 0], [17.9, 19.2, 0.5, 1, 0]] },
  },
};

// 비눗방울 막의 무지갯빛: 아이콘 전체(24 × 24 칸)를 가로질러 분홍 → 보라 → 하늘 → 살구
const IrisStops = () => (
  <>
    {stops([
      ["0", c("jelly-pink")],
      ["0.35", c("jelly-lavender")],
      ["0.65", c("jelly-aqua")],
      ["1", c("jelly-peach")],
    ])}
  </>
);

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
        {/* 몸통: 거의 투명한 유리. 가운데는 하얗게 비치고 가장자리만 색이 짙어짐 */}
        <radialGradient id={`${id}-body`} cx="0.5" cy="0.5" r="0.62" fx="0.4" fy="0.3">
          {stops([
            ["0", "white", 0.4],
            ["0.55", lightOf(token, 55), 0.22],
            ["0.85", c(token), 0.42],
            ["1", deep, 0.75],
          ])}
        </radialGradient>
        {/* 무지갯빛 막 (몸통 · 선 모두 같은 자리에서 흐르도록 userSpaceOnUse) */}
        <linearGradient id={`${id}-iris`} gradientUnits="userSpaceOnUse" x1="2" y1="2" x2="22" y2="22">
          <IrisStops />
        </linearGradient>
        <g id={`${id}-lines`}>
          {shape.lines.map((d) => (
            <path key={d} d={d} />
          ))}
          {shape.body.map((d) => (
            <path key={`o-${d}`} d={d} />
          ))}
        </g>
      </defs>

      {/* 바닥에 비치는 파스텔 그림자 */}
      <ellipse cx="80" cy="150" rx="42" ry="5.5" filter={`url(#${id}-soft)`} style={{ fill: deep, opacity: 0.22 }} />

      <g transform="translate(14 8) scale(5.5)">
        {/* 속이 찬 유리 몸통 + 그 위의 무지갯빛 막 */}
        {shape.body.map((d) => (
          <g key={`b-${d}`}>
            <path d={d} style={{ fill: `url(#${id}-body)` }} />
            <path d={d} style={{ fill: `url(#${id}-iris)`, fillOpacity: 0.3 }} />
          </g>
        ))}
        {/* 유리 선: 얇고 진한 바깥 테두리 → 맑은 색 → 무지갯빛 막 → 아래쪽 안쪽 빛 → 흐린 흰 빛 → 위쪽 날카로운 반사 */}
        <use href={`#${id}-lines`} style={stroke(deep, 2.8, 0.5)} />
        <use href={`#${id}-lines`} style={stroke(lightOf(token, 30), 2.2, 0.55)} />
        <use href={`#${id}-lines`} style={stroke(`url(#${id}-iris)`, 1.9, 0.6)} />
        <use href={`#${id}-lines`} transform="translate(0.3 0.4)" style={stroke("white", 0.7, 0.55)} filter={`url(#${id}-blur)`} />
        <use href={`#${id}-lines`} transform="translate(-0.25 -0.4)" style={stroke("white", 1, 0.4)} filter={`url(#${id}-blur)`} />
        <use href={`#${id}-lines`} transform="translate(-0.45 -0.7)" style={stroke("white", 0.3, 0.95)} />
        {/* 팔레트의 물감 방울: 작은 비눗방울 구슬 */}
        {shape.dots?.map(([x, y]) => (
          <g key={`${x}-${y}`}>
            <circle cx={x} cy={y} r={1.55} style={{ fill: `url(#${id}-iris)`, fillOpacity: 0.55, stroke: deep, strokeOpacity: 0.45, strokeWidth: 0.25 }} />
            <circle cx={x} cy={y} r={1.2} style={{ fill: "none", stroke: "white", strokeOpacity: 0.55, strokeWidth: 0.2 }} />
            <circle cx={x - 0.45} cy={y - 0.5} r={0.42} style={{ fill: "white", opacity: 0.95 }} />
          </g>
        ))}
        {/* 흰 유리 반사 */}
        {shape.specks.map(([x, y, rx, ry, rot]) => (
          <ellipse key={`${x}-${y}`} cx={x} cy={y} rx={rx} ry={ry} transform={`rotate(${rot} ${x} ${y})`} style={{ fill: "white", opacity: 0.9 }} />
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
