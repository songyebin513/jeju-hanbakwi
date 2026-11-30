// page.tsx 가 "use client" 라 제목(metadata)을 여기서 정합니다.
import type { Metadata } from "next";
import { SHOP_TEXT } from "@/lib/brand";

export const metadata: Metadata = { title: SHOP_TEXT.menu, description: SHOP_TEXT.description };

export default function ShopsLayout({ children }: { children: React.ReactNode }) {
  return children;
}
