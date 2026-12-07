// 실제 가게 카드의 사진 자리에 넣는 "종류별 그림 판" 색과 아이콘.
// 카카오맵 사진은 올린 사람에게 저작권이 있어 가져오지 않고, 종류마다 다른 색 판 + 아이콘으로 구별합니다.
// panel · ink 는 분위기 색 토큰(EXPLORE · 추천 · 지도용, 파스텔 + 번짐), solid · solidInk 는 가게 목록 카드용 선명한 단색 토큰입니다.
// Tailwind 는 소스에 "통째로 적힌" 클래스 이름만 만들기 때문에, 글자를 이어 붙이지 않고 그대로 적습니다.
import { Gift, Palette, ShoppingBag } from "lucide-react";
import type { ComponentType } from "react";
import { ExhibitIcon } from "./ExhibitIcon";
import type { PlaceCategory } from "@/lib/places";

export const PLACE_STYLE: Record<PlaceCategory, { panel: string; ink: string; solid: string; solidInk: string; icon: ComponentType<{ size?: number | string; strokeWidth?: number | string; className?: string }>; word: string }> = {
  소품샵: { panel: "bg-mood-tangerine", ink: "text-mood-tangerine-ink", solid: "bg-vivid-orange", solidInk: "text-ink", icon: ShoppingBag, word: "gift and lifestyle shop" },
  기념품샵: { panel: "bg-mood-canola", ink: "text-mood-canola-ink", solid: "bg-vivid-lemon", solidInk: "text-ink", icon: Gift, word: "souvenirs" },
  공방: { panel: "bg-mood-forest", ink: "text-mood-forest-ink", solid: "bg-vivid-peach", solidInk: "text-ink", icon: Palette, word: "handmade" },
  전시: { panel: "bg-mood-sea", ink: "text-mood-sea-ink", solid: "bg-vivid-sky", solidInk: "text-ink", icon: ExhibitIcon, word: "gallery" },
};
