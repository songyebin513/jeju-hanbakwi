"use client";

// 얇은 머리띠: 왼쪽 로고 · 가운데 영문 메뉴(SHOP / CRAFT / EXHIBITION / EDITORIAL) · 오른쪽 검색 아이콘 + 메뉴 아이콘.
// 메뉴 아이콘을 누르면 같은 메뉴와 챗봇 · 관리자 · 개인정보 문서 링크가 담긴 판이 펼쳐집니다(좁은 화면에서는 가운데 메뉴가 숨으므로).
// 메뉴의 종류 링크는 첫 화면 주소에 ?type= 을 붙이고, 첫 화면이 그 값을 읽어 종류 칩을 바꿉니다(lib/places.ts categoryFromParam).
import Link from "next/link";
import { useEffect, useState } from "react";
import { Menu, Search, X } from "lucide-react";
import { ADMIN_TEXT, AUTH_TEXT, BRAND, CHAT_TEXT, CONSENT_TEXT, NAV_TEXT } from "@/lib/brand";
import { useAuth } from "@/hooks/useAuth";

export function SiteHeader() {
  const [open, setOpen] = useState(false);
  const auth = useAuth();
  // 로그인했거나 서버 확인이 실패한 때만 로그아웃을 보여 줍니다 (둘 다 로그아웃은 할 수 있어야 해서)
  const canSignOut = auth.status === "signedIn" || auth.status === "serverError";

  // 펼친 판은 Esc 로 닫습니다
  useEffect(() => {
    if (!open) return;
    const onKey = (event: KeyboardEvent) => event.key === "Escape" && setOpen(false);
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [open]);

  const close = () => setOpen(false);

  return (
    <header className="relative z-40 text-ink">
      <div className="mx-auto flex max-w-[90rem] items-center justify-between gap-6 px-5 py-5 md:px-10">
        <Link href="/" onClick={close} className="font-display text-xl font-medium leading-none tracking-tight md:text-2xl">
          {BRAND.name}
        </Link>

        <nav aria-label="주요 메뉴" className="hidden items-center gap-9 lg:flex">
          {NAV_TEXT.menu.map((item) => (
            <Link key={item.label} href={item.href} className="eyebrow transition-colors hover:text-primary">
              {item.label}
            </Link>
          ))}
        </nav>

        <div className="flex items-center gap-5">
          <Link href="/chat" className="eyebrow hidden hover:text-primary md:inline">
            {CHAT_TEXT.navLink} ↗
          </Link>
          {/* 관리자인지는 /admin 이 서버에 물어 정합니다. 관리자가 아니면 "관리자만 쓸 수 있어요" 안내가 보입니다 */}
          <Link href="/admin" className="eyebrow hidden border border-ink px-2.5 py-1 hover:bg-ink hover:text-sand md:inline">
            {ADMIN_TEXT.navLink}
          </Link>
          {canSignOut && (
            <button type="button" onClick={() => void auth.signOut()} className="eyebrow hidden hover:text-primary md:inline">
              {AUTH_TEXT.signOut}
            </button>
          )}
          <span aria-hidden="true" className="hidden h-4 w-px bg-line md:block" />
          <Link href={NAV_TEXT.searchHref} onClick={close} aria-label={NAV_TEXT.search} className="hover:text-primary">
            <Search size={19} strokeWidth={1.5} />
          </Link>
          <button
            type="button"
            onClick={() => setOpen((v) => !v)}
            aria-expanded={open}
            aria-controls="site-menu"
            aria-label={open ? NAV_TEXT.closeMenu : NAV_TEXT.openMenu}
            className="hover:text-primary"
          >
            {open ? <X size={22} strokeWidth={1.5} /> : <Menu size={22} strokeWidth={1.5} />}
          </button>
        </div>
      </div>

      {open && (
        <div id="site-menu" className="absolute inset-x-0 top-full border-y border-line bg-sand">
          <div className="mx-auto grid max-w-[90rem] gap-8 px-5 py-8 md:grid-cols-[2fr_1fr] md:px-10">
            <nav aria-label="전체 메뉴" className="flex flex-col">
              {NAV_TEXT.menu.map((item, i) => (
                <Link
                  key={item.label}
                  href={item.href}
                  onClick={close}
                  className="group flex items-baseline gap-4 border-b border-line py-3 font-display text-4xl uppercase headline hover:text-primary md:text-6xl"
                >
                  <span className="eyebrow text-muted">0{i + 1}</span>
                  {item.label}
                </Link>
              ))}
            </nav>
            <div className="flex flex-col gap-3 text-sm">
              <Link href="/chat" onClick={close} className="hover:text-primary">{CHAT_TEXT.navLink} ↗</Link>
              <Link href="/admin" onClick={close} className="hover:text-primary">{ADMIN_TEXT.navLink}</Link>
              {canSignOut && (
                <button
                  type="button"
                  onClick={() => {
                    close();
                    void auth.signOut();
                  }}
                  className="text-left hover:text-primary"
                >
                  {AUTH_TEXT.signOut}
                </button>
              )}
              <span className="my-2 h-px bg-line" />
              <Link href="/privacy" onClick={close} className="text-muted hover:text-ink">{CONSENT_TEXT.policyLink}</Link>
              <Link href="/consent" onClick={close} className="text-muted hover:text-ink">{CONSENT_TEXT.consentLink}</Link>
              <p className="mt-auto break-keep text-xs text-muted">{BRAND.tagline}</p>
            </div>
          </div>
        </div>
      )}
    </header>
  );
}
