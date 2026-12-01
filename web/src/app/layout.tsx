import type { Metadata, Viewport } from "next";
import "./globals.css";
import Link from "next/link";
import { BRAND, FOOTER_TEXT, LANDING_TEXT } from "@/lib/brand";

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
        {/* 위에 붙어 따라오는 얇은 메뉴: 왼쪽 이름, 오른쪽 짙은 알약 버튼 하나 */}
        <header className="sticky top-0 z-40 bg-sand/85 backdrop-blur">
          <div className="mx-auto flex h-16 max-w-6xl items-center justify-between px-4">
            <Link href="/" className="text-lg font-black tracking-tight">
              {BRAND.name}
              <span className="text-primary">.</span>
            </Link>
            <a href="#shops" className="rounded-pill bg-ink px-4 py-2 text-sm font-bold text-sand hover:bg-primary">
              {LANDING_TEXT.navCta}
            </a>
          </div>
        </header>
        {/* 각 화면이 가로 띠(섹션)마다 폭을 정하므로 main 에는 폭 제한을 두지 않습니다 */}
        <main>{children}</main>
        <footer className="border-t border-line bg-sand">
          <div className="mx-auto flex max-w-6xl flex-col gap-4 px-4 py-12 md:flex-row md:items-end md:justify-between">
            <div className="space-y-1">
              <p className="text-3xl font-black tracking-tight md:text-5xl">
                {BRAND.name}
                <span className="text-primary">.</span>
              </p>
              <p className="font-serif italic text-muted">{BRAND.tagline}</p>
            </div>
            <p className="text-xs text-muted">{FOOTER_TEXT.note}</p>
          </div>
        </footer>
      </body>
    </html>
  );
}
