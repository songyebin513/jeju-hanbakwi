import type { NextConfig } from "next";

// 교재용으로 설정을 최소로 유지합니다.
const nextConfig: NextConfig = {
  // 예전 주소로 들어와도 첫 화면(실제 가게 목록)으로 보냅니다.
  // 해안 화면과 지어낸 가게 20곳의 미리 보기는 없앴고, 실제 가게 목록(/places)은 첫 화면으로 옮겼습니다.
  async redirects() {
    return [
      { source: "/places", destination: "/", permanent: false },
      { source: "/shops", destination: "/", permanent: false },
      { source: "/coast", destination: "/", permanent: false },
    ];
  },
  // 모든 화면에 붙이는 보안 헤더.
  // 왜: 남의 사이트가 우리 화면을 몰래 띄워 클릭을 유도하는 것(클릭재킹)과, 쓰지 않는 기기 권한 요청을 막습니다.
  async headers() {
    return [
      {
        source: "/(.*)",
        headers: [
          { key: "X-Frame-Options", value: "DENY" },
          { key: "Content-Security-Policy", value: "frame-ancestors 'none'" },
          { key: "X-Content-Type-Options", value: "nosniff" },
          { key: "Referrer-Policy", value: "strict-origin-when-cross-origin" },
          // 위치는 "내 위치 쓰기"(챗봇 · 근처 가게)에서 이 사이트만 씁니다. 카메라 · 마이크는 쓰지 않습니다.
          { key: "Permissions-Policy", value: "camera=(), microphone=(), geolocation=(self)" },
        ],
      },
    ];
  },
  // 관리자가 올린 가게 사진은 Supabase Storage 공개 버킷(place-photos)의 https 주소입니다.
  // next/image 는 허락한 바깥 주소만 받으므로 그 버킷 경로만 엽니다(다른 사이트 사진은 여전히 막힘).
  images: {
    remotePatterns: [{ protocol: "https", hostname: "*.supabase.co", pathname: "/storage/v1/object/public/place-photos/**" }],
  },
  // Tailwind CSS v4 를 Turbopack 에서 처리하는 설정 (create-next-app 이 만들어 준 그대로)
  turbopack: {
    rules: {
      "*.css": {
        loaders: ["@tailwindcss/turbopack"],
        as: "*.css",
      },
    },
  },
};

export default nextConfig;
