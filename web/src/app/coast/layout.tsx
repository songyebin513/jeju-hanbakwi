// page.tsx 가 "use client" 라 제목(metadata)을 여기서 정합니다.
import type { Metadata } from "next";
import { COAST_TEXT } from "@/lib/brand";

export const metadata: Metadata = { title: COAST_TEXT.menu, description: COAST_TEXT.description };

export default function CoastLayout({ children }: { children: React.ReactNode }) {
  return children;
}
