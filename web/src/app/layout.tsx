import type { Metadata, Viewport } from "next";
import "./globals.css";
import Link from "next/link";
import { BRAND, COAST_TEXT, SHOP_TEXT } from "@/lib/brand";

export const metadata: Metadata = {
  title: { default: `${BRAND.name} - ${BRAND.tagline}`, template: `%s | ${BRAND.name}` },
  description: BRAND.description,
};

export const viewport: Viewport = { themeColor: "#0B6BCB" };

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
        <header className="border-b border-line bg-surface">
          <div className="mx-auto flex h-14 max-w-6xl items-center gap-6 px-4">
            <Link href="/" className="text-lg font-extrabold text-primary">
              {BRAND.name}
            </Link>
            <nav className="flex gap-4 text-sm font-semibold text-muted">
              <Link href="/coast" className="hover:text-ink">
                {COAST_TEXT.menu}
              </Link>
              <Link href="/shops" className="hover:text-ink">
                {SHOP_TEXT.menu}
              </Link>
            </nav>
          </div>
        </header>
        <main className="mx-auto w-full max-w-6xl px-4 pb-12 pt-6">{children}</main>
      </body>
    </html>
  );
}
