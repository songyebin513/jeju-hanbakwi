// 첫 화면 머리의 큰 제주 풍경 그림 3장 (SVG, 그림 파일 · 라이브러리 없이).
// 가게 사진은 저작권 때문에 가져오지 않기로 해서, 사진 대신 차분한 색으로 그린 풍경을 씁니다:
// 01 바다 위 분화구 섬 · 02 오름 능선 · 03 돌담과 바다. 장식이라 화면 읽기 프로그램은 건너뜁니다.
// 색은 globals.css 의 scene-* 토큰(회청 · 세이지 · 오프화이트 계열)만 쓰고, 코랄은 02 의 해 한 점에만 씁니다.
import { useId } from "react";

type Props = { scene: number; className?: string };

export function HeroArt({ scene, className = "" }: Props) {
  const id = useId().replace(/:/g, "");
  return (
    <svg
      viewBox="0 0 800 900"
      preserveAspectRatio="xMidYMid slice"
      className={className}
      aria-hidden="true"
      focusable="false"
    >
      <defs>
        <filter id={`${id}-blur`} x="-50%" y="-50%" width="200%" height="200%">
          <feGaussianBlur stdDeviation="18" />
        </filter>
        <filter id={`${id}-grain`}>
          <feTurbulence type="fractalNoise" baseFrequency="0.9" numOctaves="2" stitchTiles="stitch" />
          <feColorMatrix values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 0.06 0" />
        </filter>
        <linearGradient id={`${id}-sky`} x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" style={{ stopColor: scene === 1 ? "var(--color-scene-dusk)" : "var(--color-scene-sky)" }} />
          <stop offset="1" style={{ stopColor: scene === 1 ? "var(--color-scene-dusk-low)" : "var(--color-scene-sky-low)" }} />
        </linearGradient>
        <linearGradient id={`${id}-sea`} x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" style={{ stopColor: "var(--color-scene-sea)" }} />
          <stop offset="1" style={{ stopColor: "var(--color-scene-sea-deep)" }} />
        </linearGradient>
        <linearGradient id={`${id}-land`} x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" style={{ stopColor: "var(--color-scene-land)" }} />
          <stop offset="1" style={{ stopColor: "var(--color-scene-land-deep)" }} />
        </linearGradient>
      </defs>

      <rect width="800" height="900" fill={`url(#${id}-sky)`} />
      {/* 흐린 구름 */}
      <g filter={`url(#${id}-blur)`} fill="white" opacity="0.75">
        <ellipse cx="560" cy="330" rx="170" ry="34" />
        <ellipse cx="250" cy="250" rx="120" ry="22" />
        <ellipse cx="660" cy="190" rx="90" ry="18" />
      </g>

      {scene === 0 && (
        <g>
          {/* 바다 위 분화구 섬 (성산일출봉을 떠올리게 하는 평평한 꼭대기) */}
          <rect y="610" width="800" height="290" fill={`url(#${id}-sea)`} />
          <path
            d="M230,612 C290,600 330,560 380,520 C410,494 430,470 470,462 C520,452 560,456 600,470 C640,486 660,520 700,548 C740,576 790,596 800,604 L800,612 Z"
            fill={`url(#${id}-land)`}
          />
          <path d="M470,462 C520,452 560,456 600,470 C580,476 540,474 500,476 Z" fill="var(--color-scene-land-light)" opacity="0.8" />
          <path d="M380,520 C420,540 470,560 520,600 L460,612 L300,612 C330,590 350,550 380,520 Z" fill="var(--color-scene-shadow)" opacity="0.5" />
          {/* 물결 빛 */}
          <g stroke="white" strokeOpacity="0.28" strokeWidth="1.2">
            {[650, 690, 735, 785, 840].map((y, i) => (
              <line key={y} x1={60 + i * 40} y1={y} x2={360 + i * 70} y2={y} />
            ))}
          </g>
        </g>
      )}

      {scene === 1 && (
        <g>
          {/* 노을 무렵 오름 능선 겹겹이 */}
          <circle cx="250" cy="420" r="34" fill="var(--color-primary)" opacity="0.55" />
          <path d="M0,560 C120,470 240,450 360,500 C470,546 560,450 690,440 C740,436 780,450 800,460 L800,900 L0,900 Z" fill="var(--color-scene-hill-1)" />
          <path d="M0,640 C150,560 260,580 380,610 C500,640 600,560 800,580 L800,900 L0,900 Z" fill="var(--color-scene-hill-2)" />
          <path d="M0,740 C180,680 320,700 460,720 C600,740 700,690 800,700 L800,900 L0,900 Z" fill="var(--color-scene-hill-3)" />
          <path d="M0,830 C200,800 420,820 800,800 L800,900 L0,900 Z" fill="var(--color-scene-hill-4)" />
        </g>
      )}

      {scene === 2 && (
        <g>
          {/* 바다 → 풀밭 → 검은 현무암 돌담 */}
          <rect y="520" width="800" height="120" fill={`url(#${id}-sea)`} />
          <path d="M0,600 C200,580 420,590 800,560 L800,900 L0,900 Z" fill="var(--color-scene-field)" />
          <path d="M0,700 C220,670 480,680 800,640 L800,900 L0,900 Z" fill="var(--color-scene-field-deep)" />
          <g fill="var(--color-scene-stone)">
            {Array.from({ length: 22 }, (_, i) => {
              const x = i * 40 - 10;
              const y = 760 - i * 5 + (i % 3) * 6;
              return <ellipse key={i} cx={x} cy={y} rx={26 + (i % 4) * 3} ry={18 + (i % 3) * 3} />;
            })}
          </g>
          <rect y="790" width="800" height="110" fill="var(--color-scene-stone-deep)" />
          {/* 작은 흰 집 한 채 */}
          <rect x="560" y="560" width="70" height="40" fill="var(--color-scene-house)" />
          <path d="M552,562 L595,540 L638,562 Z" fill="var(--color-scene-roof)" />
        </g>
      )}

      <rect width="800" height="900" filter={`url(#${id}-grain)`} />
    </svg>
  );
}
