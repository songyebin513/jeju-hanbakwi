import type { Metadata, Viewport } from "next";
import "./globals.css";
import Link from "next/link";
import { BRAND, CHAT_TEXT } from "@/lib/brand";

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
            <Link href="/" className="shrink-0 text-lg font-black tracking-tight">
              {BRAND.name}
            </Link>
            {/* 한글은 기울인 세리프가 어색해 보여, 본문과 같은 Pretendard 로 곧게 · 자간을 살짝 넓혀 깔끔하게 */}
            {/* 구글 로그인은 켜지 않기로 해서 로그인 버튼 자리는 비워 둡니다 (components/AuthButton.tsx 는 나중을 위해 남김) */}
            <div className="flex min-w-0 items-center gap-3 pl-3">
              {/* 소개 글도 첫 화면으로 가는 버튼. 챗봇 버튼과 짝이 되게 테두리만 있는 알약 모양으로 둡니다. */}
              <Link
                href="/"
                className="hidden truncate rounded-pill border border-sand/40 px-4 py-1.5 text-xs font-medium tracking-wide text-sand/85 hover:border-sand hover:text-sand sm:block sm:text-sm"
              >
                {BRAND.tagline}
              </Link>
              <Link href="/chat" className="shrink-0 rounded-pill bg-primary px-4 py-1.5 text-sm font-semibold text-sand hover:bg-primary-dark">
                {CHAT_TEXT.navLink}
              </Link>
            </div>
          </div>
        </header>
        <main className="mx-auto w-full max-w-6xl px-4 pb-12 pt-6">{children}</main>
      </body>
    </html>
  );
}
