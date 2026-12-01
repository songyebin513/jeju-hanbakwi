import type { Metadata, Viewport } from "next";
import "./globals.css";
import Link from "next/link";
import { BRAND, NAV_TEXT } from "@/lib/brand";

export const metadata: Metadata = {
  title: { default: `${BRAND.name} - ${BRAND.tagline}`, template: `%s | ${BRAND.name}` },
  description: BRAND.description,
};

export const viewport: Viewport = { themeColor: "#C22921" };

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="ko">
      <head>
        {/* Pretendard 글꼴. 불러오지 못하면 globals.css 의 시스템 글꼴로 대체됩니다. */}
        <link
          rel="stylesheet"
          href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/variable/pretendardvariable-dynamic-subset.min.css"
        />
      </head>
      <body className="min-h-screen antialiased">
        {/* 잡지 머리띠처럼 짙은 와인빛 띠 위에 크림색 글자 */}
        <header className="bg-ink text-sand">
          <div className="mx-auto flex h-14 max-w-6xl items-center justify-between px-4">
            <Link href="/" className="text-lg font-black tracking-tight">
              {BRAND.name}
            </Link>
            <div className="flex items-center gap-5">
              {/* 한글은 기울인 세리프가 어색해 보여, 본문과 같은 Pretendard 로 곧게 · 자간을 살짝 넓혀 깔끔하게 */}
              {/* 구글 로그인은 켜지 않기로 해서 로그인 버튼 자리는 비워 둡니다 (components/AuthButton.tsx 는 나중을 위해 남김) */}
              <span className="hidden text-sm font-medium tracking-wide text-sand/75 lg:block">{BRAND.tagline}</span>
              {/* 두 화면 사이 이동: 미리 보기(지어낸 20곳) · 실제 가게(카카오맵 549곳) */}
              <nav aria-label="화면" className="flex gap-4 text-sm font-semibold">
                <Link href="/" className="hover:underline">
                  {NAV_TEXT.preview}
                </Link>
                <Link href="/places" className="hover:underline">
                  {NAV_TEXT.places}
                </Link>
              </nav>
            </div>
          </div>
        </header>
        <main className="mx-auto w-full max-w-6xl px-4 pb-12 pt-6">{children}</main>
      </body>
    </html>
  );
}
