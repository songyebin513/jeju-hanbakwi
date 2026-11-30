"use client";

// 소품샵 미리 보기 화면의 상태(종류 · 지역 · 분위기 · 검색어 · 열어 본 가게)를 관리합니다.
// 계산은 lib/shops.ts 의 순수 함수에 맡깁니다.
import { useState } from "react";
import { countByCategory, findShops, SHOPS, toggleMood, type ShopMood } from "@/lib/shops";

export function useShopBrowse() {
  const [category, setCategory] = useState("전체");
  const [area, setArea] = useState("전체 지역");
  const [moods, setMoods] = useState<ShopMood[]>([]);
  const [q, setQ] = useState("");
  const [openId, setOpenId] = useState<string | null>(null);

  return {
    category,
    setCategory,
    counts: countByCategory(SHOPS),
    area,
    setArea,
    moods,
    toggleMood: (mood: ShopMood) => setMoods((prev) => toggleMood(prev, mood)),
    q,
    setQ,
    reset: () => {
      setCategory("전체");
      setArea("전체 지역");
      setMoods([]);
      setQ("");
    },
    items: findShops(SHOPS, { category, area, moods, q }),
    opened: SHOPS.find((shop) => shop.id === openId) ?? null,
    open: setOpenId,
    close: () => setOpenId(null),
  };
}
