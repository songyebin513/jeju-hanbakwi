// 분위기 → 색 클래스, 종류 → 아이콘 짝을 한 곳에 모았습니다.
// Tailwind 는 소스에 "통째로 적힌" 클래스 이름만 만들기 때문에, 글자를 이어 붙이지 않고 그대로 적습니다.
import { BookOpen, Frame, Gift, LayoutGrid, Palette, ShoppingBag, type LucideIcon } from "lucide-react";
import type { ShopMood } from "@/lib/shops";

export const MOOD_STYLE: Record<ShopMood, { panel: string; ink: string; dot: string; chip: string }> = {
  바다: { panel: "bg-mood-sea", ink: "text-mood-sea-ink", dot: "bg-mood-sea-ink", chip: "border-mood-sea-ink bg-mood-sea text-mood-sea-ink" },
  귤빛: { panel: "bg-mood-tangerine", ink: "text-mood-tangerine-ink", dot: "bg-mood-tangerine-ink", chip: "border-mood-tangerine-ink bg-mood-tangerine text-mood-tangerine-ink" },
  현무암: { panel: "bg-mood-stone", ink: "text-mood-stone-ink", dot: "bg-mood-stone-ink", chip: "border-mood-stone-ink bg-mood-stone text-mood-stone-ink" },
  오름: { panel: "bg-mood-forest", ink: "text-mood-forest-ink", dot: "bg-mood-forest-ink", chip: "border-mood-forest-ink bg-mood-forest text-mood-forest-ink" },
  유채: { panel: "bg-mood-canola", ink: "text-mood-canola-ink", dot: "bg-mood-canola-ink", chip: "border-mood-canola-ink bg-mood-canola text-mood-canola-ink" },
};

export const CATEGORY_ICON: Record<string, LucideIcon> = {
  전체: LayoutGrid,
  소품샵: ShoppingBag,
  기념품샵: Gift,
  공방: Palette,
  "책방·문구": BookOpen,
  전시: Frame,
};
