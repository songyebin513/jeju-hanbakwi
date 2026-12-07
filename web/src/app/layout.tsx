import type { Metadata, Viewport } from "next";
import "./globals.css";
import Link from "next/link";
import { Instrument_Serif, Inter_Tight } from "next/font/google";
import { SiteHeader } from "@/components/SiteHeader";
import { BRAND, CONSENT_TEXT } from "@/lib/brand";

export const metadata: Metadata = {
  title: { default: `${BRAND.name} - ${BRAND.tagline}`, template: `%s | ${BRAND.name}` },
  description: BRAND.description,
};

export const viewport: Viewport = { themeColor: "#DFE2D6" };

// 큰 영문 대문자 제목용 산세리프 + VIBE 같은 기울인 세리프. 빌드 때 받아 함께 내보내므로 화면에서 외부 글꼴 주소를 부르지 않습니다.
const grotesk = Inter_Tight({ subsets: ["latin"], weight: ["400", "500", "600"], variable: "--font-grotesk" });
const serif = Instrument_Serif({ subsets: ["latin"], weight: "400", style: ["normal", "italic"], variable: "--font-editorial-serif" });

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="ko" className={`${grotesk.variable} ${serif.variable}`}>
      <head>
        {/* Pretendard 글꼴. 불러오지 못하면 globals.css 의 시스템 글꼴로 대체됩니다. */}
        <link
          rel="stylesheet"
          href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/variable/pretendardvariable-dynamic-subset.min.css"
        />
      </head>
      <body className="min-h-screen antialiased">
        <SiteHeader />
        <main className="mx-auto w-full max-w-[90rem] px-5 pb-16 md:px-10">{children}</main>
        {/* 개인정보 문서 링크: 로그인 없이 누구나 볼 수 있습니다 */}
        <footer className="mx-auto flex w-full max-w-[90rem] flex-wrap items-center gap-x-5 gap-y-1 border-t border-line px-5 py-6 text-xs text-muted md:px-10">
          <span className="mr-auto font-display text-sm font-medium text-ink">{BRAND.name}</span>
          <Link href="/privacy" className="hover:text-ink">{CONSENT_TEXT.policyLink}</Link>
          <Link href="/consent" className="hover:text-ink">{CONSENT_TEXT.consentLink}</Link>
          <span>({CONSENT_TEXT.footerNote})</span>
        </footer>
      </body>
    </html>
  );
}
