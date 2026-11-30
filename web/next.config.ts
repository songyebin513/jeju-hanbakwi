import type { NextConfig } from "next";

// 교재용으로 설정을 최소로 유지합니다.
const nextConfig: NextConfig = {
  // 예전 주소로 들어와도 첫 화면(소품샵 미리 보기)으로 보냅니다. 해안 화면은 없앴습니다.
  async redirects() {
    return [
      { source: "/shops", destination: "/", permanent: false },
      { source: "/coast", destination: "/", permanent: false },
    ];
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
