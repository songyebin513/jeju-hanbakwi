"use client";

// 해안 미리 보기 화면의 상태(탭 · 검색어 · 거르기 · 정렬 · 열어 본 카드)를 한 곳에서 관리합니다.
// 계산은 lib/coast.ts 의 순수 함수에 맡기고, 여기서는 상태만 들고 있습니다.
import { useState } from "react";
import {
  browseCoast,
  COAST_SPOTS,
  countByKind,
  toggleFilter,
  type CoastFilters,
  type CoastKind,
  type CoastSort,
  type FilterKey,
} from "@/lib/coast";

export function useCoastBrowse() {
  const [kind, setKindState] = useState<CoastKind>("명소");
  const [q, setQ] = useState("");
  const [filters, setFilters] = useState<CoastFilters>({});
  const [sort, setSort] = useState<CoastSort>("추천순");
  const [openId, setOpenId] = useState<string | null>(null);

  const items = browseCoast(COAST_SPOTS, { kind, q, filters, sort });
  const opened = COAST_SPOTS.find((spot) => spot.id === openId) ?? null;

  return {
    kind,
    // 탭을 바꾸면 거르기 조건은 지웁니다 (포구에 없는 조건이 남아 결과가 비지 않게)
    setKind: (next: CoastKind) => {
      setKindState(next);
      setFilters({});
    },
    counts: countByKind(COAST_SPOTS),
    q,
    setQ,
    filters,
    toggle: (key: FilterKey, value: string) => setFilters((prev) => toggleFilter(prev, key, value)),
    clearFilters: () => {
      setFilters({});
      setQ("");
    },
    sort,
    setSort,
    items,
    opened,
    open: setOpenId,
    close: () => setOpenId(null),
  };
}
