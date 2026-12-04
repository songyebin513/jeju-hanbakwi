// 가게 시트 머리에 넣는 "투명한 젤리" 종류별 그림 (SVG 한 장, 그림 파일 · 라이브러리 없이).
// 실제 물건 대신 어울리는 추상 형태로: 소품샵 = 방울 송이, 기념품샵 = 무지갯빛 캡슐, 공방 = 말랑한 가지, 전시 = 엉킨 리본.
// 젤리처럼 보이게 하는 방법: 가운데는 옅고 투명하게 · 가장자리는 진하게(빛이 두껍게 지나감) · 위쪽 흰 반사 · 아래쪽 빛 고임.
// 색은 globals.css 토큰(var(--color-…))만 쓰고, 그늘은 color-mix 로 토큰끼리 섞습니다 → 토큰을 바꾸면 그림 색도 따라 바뀝니다.
// 장식이라 화면 읽기 프로그램은 건너뜁니다(종류 이름은 옆 글자로 읽힘).
import { useId } from "react";
import type { PlaceCategory } from "@/lib/places";

const c = (name: string) => `var(--color-${name})`;
// 두 토큰을 섞은 색 (그늘 · 밝은 면)
const mix = (a: string, b: string, aPercent: number) => `color-mix(in srgb, ${c(a)} ${aPercent}%, ${c(b)})`;

type Stop = [offset: string, color: string, opacity?: number];
const stops = (list: Stop[]) =>
  list.map(([offset, color, opacity = 1]) => <stop key={offset} offset={offset} style={{ stopColor: color, stopOpacity: opacity }} />);

// 공통 준비물: 흐림 필터 두 개(반사 · 빛 고임을 부드럽게)
const Filters = ({ id }: { id: string }) => (
  <>
    <filter id={`${id}-soft`} x="-50%" y="-50%" width="200%" height="200%">
      <feGaussianBlur stdDeviation="2" />
    </filter>
    <filter id={`${id}-glow`} x="-50%" y="-50%" width="200%" height="200%">
      <feGaussianBlur stdDeviation="5" />
    </filter>
  </>
);

// 젤리 공 그라데이션: 가운데 투명 → 가장자리 진하게
const JellyGradient = ({ gid, base }: { gid: string; base: string }) => (
  <radialGradient id={gid} cx="0.45" cy="0.42" r="0.6" fx="0.38" fy="0.32">
    {stops([
      ["0", c("surface"), 0.5],
      ["0.5", c(base), 0.5],
      ["0.82", mix("primary", base, 25), 0.85],
      ["1", mix("primary-dark", base, 55), 1],
    ])}
  </radialGradient>
);

const Shadow = ({ id }: { id: string }) => (
  <ellipse cx="80" cy="150" rx="44" ry="5" filter={`url(#${id}-soft)`} style={{ fill: c("ink"), opacity: 0.14 }} />
);

// 젤리 공 하나: 몸통 · 가장자리 빛 · 아래 빛 고임 · 위 반사
function Ball({ id, x, y, r, base }: { id: string; x: number; y: number; r: number; base: string }) {
  return (
    <g>
      <circle cx={x} cy={y} r={r} style={{ fill: `url(#${id}-${base})` }} />
      <circle cx={x} cy={y} r={r - 0.8} style={{ fill: "none", stroke: c("surface"), strokeOpacity: 0.5, strokeWidth: 1.2 }} />
      <ellipse
        cx={x + r * 0.25}
        cy={y + r * 0.45}
        rx={r * 0.4}
        ry={r * 0.2}
        filter={`url(#${id}-soft)`}
        style={{ fill: c("surface"), opacity: 0.45 }}
      />
      <ellipse
        cx={x - r * 0.35}
        cy={y - r * 0.45}
        rx={r * 0.3}
        ry={r * 0.13}
        transform={`rotate(-30 ${x - r * 0.35} ${y - r * 0.45})`}
        style={{ fill: c("surface"), opacity: 0.9 }}
      />
      <circle cx={x + r * 0.05} cy={y - r * 0.6} r={r * 0.06} style={{ fill: c("surface"), opacity: 0.9 }} />
    </g>
  );
}

// 굵은 선을 젤리 관처럼: 진한 테두리 → 투명한 몸 → 흐린 흰 반사 세 겹. 모양은 <defs> 에 한 번만 그리고 <use> 로 겹칩니다.
function Tube({ id, shape, base, width }: { id: string; shape: string; base: string; width: number }) {
  const href = `#${id}-${shape}`;
  return (
    <g style={{ fill: "none", strokeLinecap: "round", strokeLinejoin: "round" }}>
      <use href={href} style={{ stroke: mix("primary-dark", base, 55), strokeOpacity: 0.75, strokeWidth: width + 4 }} />
      <use href={href} style={{ stroke: mix("primary", base, 20), strokeOpacity: 0.7, strokeWidth: width }} />
      <use href={href} style={{ stroke: c("surface"), strokeOpacity: 0.3, strokeWidth: width * 0.4 }} filter={`url(#${id}-soft)`} />
      <use
        href={href}
        transform="translate(-2 -2.5)"
        style={{ stroke: c("surface"), strokeOpacity: 0.8, strokeWidth: Math.max(1.5, width * 0.12) }}
      />
    </g>
  );
}

// 소품샵: 크고 작은 젤리 방울이 모인 송이
function Bubbles({ id }: { id: string }) {
  return (
    <>
      <defs>
        <Filters id={id} />
        <JellyGradient gid={`${id}-mood-tangerine`} base="mood-tangerine" />
        <JellyGradient gid={`${id}-primary`} base="primary" />
        <JellyGradient gid={`${id}-sticker`} base="sticker" />
      </defs>
      <Shadow id={id} />
      <Ball id={id} x={92} y={42} r={18} base="mood-tangerine" />
      <Ball id={id} x={60} y={66} r={30} base="mood-tangerine" />
      <Ball id={id} x={104} y={74} r={26} base="mood-tangerine" />
      <Ball id={id} x={112} y={112} r={18} base="sticker" />
      <Ball id={id} x={52} y={110} r={20} base="mood-tangerine" />
      <Ball id={id} x={82} y={104} r={30} base="mood-tangerine" />
      <Ball id={id} x={78} y={78} r={11} base="primary" />
    </>
  );
}

// 기념품샵: 비스듬히 누운 무지갯빛 젤리 캡슐
function Capsule({ id }: { id: string }) {
  return (
    <>
      <defs>
        <Filters id={id} />
        <linearGradient id={`${id}-iris`} x1="0" y1="0" x2="1" y2="1">
          {stops([
            ["0", c("sticker"), 0.85],
            ["0.35", c("mood-tangerine"), 0.7],
            ["0.65", c("mood-sea"), 0.75],
            ["1", mix("primary", "sticker", 40), 0.9],
          ])}
        </linearGradient>
        <radialGradient id={`${id}-edge`} cx="0.5" cy="0.5" r="0.55">
          {stops([
            ["0", c("surface"), 0.35],
            ["0.7", c("surface"), 0],
            ["1", c("primary-dark"), 0.6],
          ])}
        </radialGradient>
      </defs>
      <Shadow id={id} />
      <g transform="rotate(-28 80 80)">
        <rect x="50" y="18" width="60" height="124" rx="30" style={{ fill: `url(#${id}-iris)` }} />
        <rect x="50" y="18" width="60" height="124" rx="30" style={{ fill: `url(#${id}-edge)` }} />
        <rect x="51" y="19" width="58" height="122" rx="29" style={{ fill: "none", stroke: c("surface"), strokeOpacity: 0.55, strokeWidth: 1.2 }} />
        {/* 안쪽으로 비치는 빛 고임 · 왼쪽 긴 반사 */}
        <ellipse cx="88" cy="112" rx="12" ry="22" filter={`url(#${id}-glow)`} style={{ fill: c("surface"), opacity: 0.6 }} />
        <rect x="60" y="34" width="8" height="70" rx="4" filter={`url(#${id}-soft)`} style={{ fill: c("surface"), opacity: 0.85 }} />
        <circle cx="66" cy="116" r="2.5" style={{ fill: c("surface"), opacity: 0.9 }} />
      </g>
    </>
  );
}

// 공방: 손으로 빚은 듯 말랑한 가지 (끝마다 작은 방울)
function Branch({ id }: { id: string }) {
  return (
    <>
      <defs>
        <Filters id={id} />
        <JellyGradient gid={`${id}-sticker`} base="sticker" />
        <g id={`${id}-branch`}>
          <path d="M80 140 C80 118 78 100 80 82 C80 66 78 54 80 38" />
          <path d="M80 104 C70 92 58 88 50 72 C46 62 48 52 44 42" />
          <path d="M50 72 C58 64 60 54 64 46" />
          <path d="M80 84 C84 68 92 58 104 52 C108 42 106 34 110 26" />
          <path d="M104 52 C116 52 120 46 126 40" />
          <path d="M80 118 C92 112 100 112 112 104" />
        </g>
      </defs>
      <Shadow id={id} />
      <Tube id={id} shape="branch" base="mood-forest" width={12} />
      <Ball id={id} x={80} y={36} r={7} base="sticker" />
      <Ball id={id} x={44} y={40} r={6} base="sticker" />
      <Ball id={id} x={110} y={24} r={6} base="sticker" />
      <Ball id={id} x={127} y={39} r={5} base="sticker" />
    </>
  );
}

// 전시: 투명한 리본이 엉킨 덩어리
function Tangle({ id }: { id: string }) {
  return (
    <>
      <defs>
        <Filters id={id} />
        <JellyGradient gid={`${id}-sticker`} base="sticker" />
        <g id={`${id}-loops`}>
          <ellipse cx="80" cy="80" rx="46" ry="22" transform="rotate(28 80 80)" />
          <ellipse cx="78" cy="82" rx="42" ry="20" transform="rotate(-38 78 82)" />
          <ellipse cx="82" cy="78" rx="38" ry="17" transform="rotate(92 82 78)" />
          <path d="M40 104 C58 86 70 120 88 100 C104 82 114 112 128 94" />
        </g>
      </defs>
      <Shadow id={id} />
      <Tube id={id} shape="loops" base="mood-sea" width={11} />
      <Ball id={id} x={116} y={40} r={8} base="sticker" />
    </>
  );
}

const ART: Record<PlaceCategory, (props: { id: string }) => React.ReactElement> = {
  소품샵: Bubbles,
  기념품샵: Capsule,
  공방: Branch,
  전시: Tangle,
};

export function PlaceArt({ category, className }: { category: string; className?: string }) {
  // 한 화면에 그림이 여러 장 있어도 그라데이션 · 모양 이름이 겹치지 않게 고유 id 를 씁니다
  // (React 판마다 useId 에 ":" · "«" 같은 글자가 섞여 url(#…) 이 깨질 수 있어 영문 · 숫자만 남깁니다)
  const id = `art${useId().replace(/[^a-zA-Z0-9_-]/g, "")}`;
  const Art = ART[category as PlaceCategory] ?? Bubbles; // 모르는 종류가 와도 화면이 죽지 않게
  return (
    <svg viewBox="0 0 160 160" className={className} aria-hidden="true" focusable="false">
      <Art id={id} />
    </svg>
  );
}
