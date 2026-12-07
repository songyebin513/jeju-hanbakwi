import type { Metadata, Viewport } from "next";
import "./globals.css";
import Link from "next/link";
import { Archivo_Narrow } from "next/font/google";
import { ADMIN_TEXT, BRAND, CHAT_TEXT, CONSENT_TEXT } from "@/lib/brand";

export const metadata: Metadata = {
  title: { default: `${BRAND.name} - ${BRAND.tagline}`, template: `%s | ${BRAND.name}` },
  description: BRAND.description,
};

export const viewport: Viewport = { themeColor: "#FBF0E2" };

// 큰 영문 제목용 좁은 글꼴. 빌드 때 받아 함께 내보내므로 화면에서 외부 글꼴 주소를 부르지 않습니다.
const narrow = Archivo_Narrow({ subsets: ["latin"], weight: ["400", "500"], variable: "--font-narrow" });

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="ko" className={narrow.variable}>
      <head>
        {/* Pretendard 글꼴. 불러오지 못하면 globals.css 의 시스템 글꼴로 대체됩니다. */}
        <link
          rel="stylesheet"
          href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/variable/pretendardvariable-dynamic-subset.min.css"
        />
      </head>
      <body className="min-h-screen antialiased">
        {/* 잡지 화보 머리띠: 왼쪽 로고 + 그 아래 작은 대문자 소개, 오른쪽 글자 링크. 선·판 없이 글자만 */}
        <header className="text-ink">
          <div className="mx-auto flex max-w-6xl items-start justify-between gap-4 px-4 pb-4 pt-3 font-display uppercase">
            {/* 구글 로그인은 켜지 않기로 해서 로그인 버튼 자리는 비워 둡니다 (components/AuthButton.tsx 는 나중을 위해 남김) */}
            <div className="min-w-0">
              <Link href="/" className="block text-3xl leading-none tracking-tight">
                {BRAND.name}
              </Link>
              {/* 소개 글도 첫 화면으로 가는 링크 */}
              <Link href="/" className="mt-1 block truncate text-sm text-ink hover:text-muted">
                {BRAND.tagline}
              </Link>
            </div>
            <div className="flex shrink-0 items-center gap-4 pt-1 text-sm">
              <Link href="/chat" className="hover:text-muted">
                {CHAT_TEXT.navLink} ↗
              </Link>
              {/* 관리자인지는 /admin 이 서버에 물어 정합니다. 관리자가 아니면 "관리자만 쓸 수 있어요" 안내가 보입니다 */}
              <Link href="/admin" className="rounded-pill border border-ink px-3 py-1 text-xs font-semibold hover:bg-ink hover:text-sand">
                {ADMIN_TEXT.navLink}
              </Link>
            </div>
          </div>
        </header>
        <main className="mx-auto w-full max-w-6xl px-4 pb-12">{children}</main>
        {/* 개인정보 문서 링크: 로그인 없이 누구나 볼 수 있습니다 */}
        <footer className="mx-auto flex w-full max-w-6xl flex-wrap items-center gap-x-4 gap-y-1 border-t border-line px-4 py-5 text-xs text-muted">
          <Link href="/privacy" className="hover:text-ink">{CONSENT_TEXT.policyLink}</Link>
          <Link href="/consent" className="hover:text-ink">{CONSENT_TEXT.consentLink}</Link>
          <span>({CONSENT_TEXT.footerNote})</span>
        </footer>
      </body>
    </html>
  );
}
