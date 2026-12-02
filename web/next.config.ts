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
