// /places 화면의 탭 제목. 화면(page.tsx)은 "use client" 라 제목을 여기서 정합니다.
import type { Metadata } from "next";
import { PLACE_TEXT } from "@/lib/brand";

export const metadata: Metadata = { title: PLACE_TEXT.title, description: PLACE_TEXT.description };

export default function PlacesLayout({ children }: { children: React.ReactNode }) {
  return children;
}
