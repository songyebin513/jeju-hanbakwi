"use client";

// 소품샵 미리 보기 화면의 상태(불러오기 · 종류 · 지역 · 분위기 · 검색어 · 열어 본 가게)를 관리합니다.
// 가게 목록은 서버에서 한 번 받아 오고(lib/api.ts), 거르기는 lib/shops.ts 의 순수 함수에 맡깁니다.
import { useCallback, useEffect, useState } from "react";
import { errorMessage, getShops } from "@/lib/api";
import { countByCategory, findShops, toggleMood, type Shop, type ShopMood } from "@/lib/shops";

type Status = "loading" | "error" | "ready";

export function useShopBrowse() {
  const [shops, setShops] = useState<Shop[]>([]);
  const [status, setStatus] = useState<Status>("loading");
  const [error, setError] = useState("");
  const [category, setCategory] = useState("전체");
  const [area, setArea] = useState("전체 지역");
  const [moods, setMoods] = useState<ShopMood[]>([]);
  const [q, setQ] = useState("");
  const [openId, setOpenId] = useState<string | null>(null);

  const load = useCallback(async () => {
    setStatus("loading");
    try {
      setShops(await getShops());
      setStatus("ready");
    } catch (e) {
      // 서버가 꺼져 있어도 화면이 죽지 않고 오류 상자와 "다시 시도"를 보여 줍니다
      setError(errorMessage(e));
      setStatus("error");
    }
  }, []);

  useEffect(() => {
    // 처음 한 번 서버에서 가게를 받아 옵니다. 상태는 응답이 온 뒤에 바뀝니다.
    // eslint-disable-next-line react-hooks/set-state-in-effect
    void load();
  }, [load]);

  return {
    status,
    error,
    retry: load,
    category,
    setCategory,
    counts: countByCategory(shops),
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
    items: findShops(shops, { category, area, moods, q }),
    opened: shops.find((shop) => shop.id === openId) ?? null,
    open: setOpenId,
    close: () => setOpenId(null),
  };
}
