// 첫 화면 큰 그림: 해 질 녘 제주 바다 일러스트. 성산일출봉(분화구가 있는 가파른 봉우리)과 멀리 비양도, 해 · 구름 · 물결.
// 사진 대신 SVG 로 직접 그려 저작권 걱정이 없고, 색은 globals.css 토큰만 써서 테마를 바꾸면 같이 바뀝니다.
// 왼쪽 위는 하늘만 비워 둡니다: 그 위로 큰 제목 글자가 걸치기 때문입니다.
const mix = (token: string, pct: number, base = "sand") => `color-mix(in srgb, var(--color-${token}) ${pct}%, var(--color-${base}))`;

export function HeroIllustration() {
  return (
    <svg
      viewBox="0 0 400 500"
      preserveAspectRatio="xMidYMax slice"
      className="absolute inset-0 h-full w-full"
      aria-hidden="true"
      focusable="false"
    >
      <defs>
        <linearGradient id="hero-sky" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" style={{ stopColor: mix("mood-sea", 55) }} />
          <stop offset="0.6" style={{ stopColor: mix("mood-tangerine", 62) }} />
          <stop offset="1" style={{ stopColor: mix("mood-canola", 70) }} />
        </linearGradient>
        <linearGradient id="hero-sea" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" style={{ stopColor: mix("mood-sea", 70) }} />
          <stop offset="1" style={{ stopColor: mix("mood-sea", 40) }} />
        </linearGradient>
        <radialGradient id="hero-sun-halo">
          <stop offset="0" style={{ stopColor: "var(--color-mood-canola)", stopOpacity: 0.55 }} />
          <stop offset="1" style={{ stopColor: "var(--color-mood-canola)", stopOpacity: 0 }} />
        </radialGradient>
      </defs>

      {/* 하늘 */}
      <rect width="400" height="500" fill="url(#hero-sky)" />

      {/* 해와 번지는 빛 */}
      <circle cx="262" cy="262" r="120" fill="url(#hero-sun-halo)" />
      <circle cx="262" cy="262" r="42" style={{ fill: "var(--color-mood-canola)" }} />

      {/* 구름 */}
      <g style={{ fill: "var(--color-mood-stone)" }} opacity="0.32">
        <path d="M30 120c0-14 12-22 26-20 6-12 26-12 32 2 14-2 24 8 22 18H30z" />
        <path d="M250 70c0-10 9-16 19-14 5-9 19-9 24 1 10-1 17 6 16 13h-59z" />
        <path d="M300 170c0-8 7-12 15-11 4-7 15-7 19 1 8-1 13 5 12 10h-46z" />
      </g>

      {/* 바다 */}
      <rect y="318" width="400" height="182" fill="url(#hero-sea)" />
      {/* 해가 바다에 비친 길 */}
      <g style={{ fill: "var(--color-mood-canola)" }} opacity="0.55">
        <rect x="232" y="326" width="60" height="3" rx="1.5" />
        <rect x="240" y="338" width="44" height="3" rx="1.5" />
        <rect x="246" y="350" width="32" height="3" rx="1.5" />
        <rect x="252" y="362" width="20" height="3" rx="1.5" />
      </g>

      {/* 멀리 비양도: 둥근 오름 하나와 작은 혹 */}
      <path
        d="M40 320c6-20 22-30 38-30 8-8 22-8 28 2 12 2 20 14 22 28z"
        style={{ fill: mix("mood-forest", 55, "mood-sea") }}
      />
      <path d="M44 320c6-12 18-20 30-21" fill="none" style={{ stroke: "var(--color-mood-stone)" }} strokeWidth="1.5" opacity="0.5" />

      {/* 성산일출봉: 가파른 바다쪽 벼랑 + 분화구 테두리 + 오른쪽으로 이어지는 땅 */}
      <path
        d="M196 324c24-6 40-46 52-92l8-8c6 8 14 8 22 0l10-6c10 26 24 64 46 82l66 6v50H196z"
        style={{ fill: mix("mood-forest", 70, "ink") }}
      />
      {/* 위쪽 풀빛 능선 */}
      <path
        d="M248 232l8-8c6 8 14 8 22 0l10-6c6 16 14 36 24 52-18-10-30-28-38-46-8 10-18 12-26 8-6 18-12 32-22 42 4-12 10-26 14-42z"
        style={{ fill: "var(--color-mood-forest)" }}
        opacity="0.9"
      />
      {/* 벼랑의 세로 주름 */}
      <g fill="none" style={{ stroke: "var(--color-mood-stone)" }} strokeWidth="1.2" opacity="0.35">
        <path d="M232 258c-4 20-12 40-24 56" />
        <path d="M242 250c-3 22-10 44-20 66" />
        <path d="M252 244c-2 24-6 46-14 72" />
      </g>

      {/* 물결 세 겹 */}
      <path d="M0 392c30-10 60-10 90 0s60 10 90 0 60-10 90 0 60 10 90 0 40-6 40-6v114H0z" style={{ fill: mix("mood-sea", 55) }} opacity="0.7" />
      <path d="M0 430c30-10 60-10 90 0s60 10 90 0 60-10 90 0 60 10 90 0 40-6 40-6v76H0z" style={{ fill: mix("mood-sea", 45) }} opacity="0.85" />
      <path d="M0 468c30-8 60-8 90 0s60 8 90 0 60-8 90 0 60 8 90 0 40-4 40-4v36H0z" style={{ fill: mix("mood-forest", 55, "ink") }} />

      {/* 갈매기 */}
      <g fill="none" style={{ stroke: "var(--color-mood-stone)" }} strokeWidth="2" strokeLinecap="round" opacity="0.8">
        <path d="M120 200q8-9 16 0q8-9 16 0" />
        <path d="M168 232q6-7 12 0q6-7 12 0" />
      </g>
    </svg>
  );
}
