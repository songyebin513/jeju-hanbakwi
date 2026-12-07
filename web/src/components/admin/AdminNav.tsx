// 관리자 화면 위쪽의 "가게 | 사용자" 이동 줄. 지금 보는 쪽은 눌린 모양으로 보여 줍니다.
import Link from "next/link";
import { ADMIN_USER_TEXT } from "@/lib/brand";

export function AdminNav({ current }: { current: "places" | "users" }) {
  const item = (href: string, key: "places" | "users", label: string) => (
    <Link
      href={href}
      aria-current={current === key ? "page" : undefined}
      className={`rounded-pill px-4 py-1.5 text-sm font-semibold ${
        current === key ? "bg-primary text-sand" : "border border-line bg-surface text-ink hover:bg-tile"
      }`}
    >
      {label}
    </Link>
  );
  return (
    <nav className="flex gap-2" aria-label="관리자 메뉴">
      {item("/admin", "places", ADMIN_USER_TEXT.navPlaces)}
      {item("/admin/users", "users", ADMIN_USER_TEXT.navUsers)}
    </nav>
  );
}
