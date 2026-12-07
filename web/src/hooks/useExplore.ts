"use client";

// 첫 화면 EXPLORE JEJU(종류별 가게 수)와 CURATED PICKS(종류별 추천 공간)에 쓰는 자료.
// 종류마다 GET /places 를 한 번씩 불러, total 은 EXPLORE 의 개수로, 받은 목록은 pickCurated 로 골라 추천에 씁니다.
// 같은 요청 하나로 두 영역을 채워 서버를 덜 부릅니다. 서버가 꺼져 있으면 status 가 "error" 가 되고 화면은 그대로 둡니다.
import { useCallback, useEffect, useState } from "react";
import { getPlaces } from "@/lib/api";
import { pickCurated, PLACE_MAX_PAGE_SIZE, type Place } from "@/lib/places";

type Status = "loading" | "error" | "ready";

const PICKS_PER_CATEGORY = 2;

export function useExplore(categories: string[]) {
  const [status, setStatus] = useState<Status>("loading");
  const [counts, setCounts] = useState<Record<string, number>>({});
  const [picks, setPicks] = useState<Place[]>([]);
  const [attempt, setAttempt] = useState(0);
  const key = categories.join("|"); // 배열이 매번 새로 만들어져도 같은 종류면 다시 부르지 않게

  useEffect(() => {
    let alive = true;
    const kinds = key.split("|");
    Promise.all(kinds.map((category) => getPlaces({ category, area: "전체 지역", q: "" }, null, PLACE_MAX_PAGE_SIZE)))
      .then((pages) => {
        if (!alive) return;
        setCounts(Object.fromEntries(pages.map((page, i) => [kinds[i], page.total])));
        // 종류를 번갈아 놓아(소품샵 → 공방 → 전시 → 소품샵 …) 한 종류만 몰리지 않게
        const perKind = pages.map((page) => pickCurated(page.items, PICKS_PER_CATEGORY));
        const mixed: Place[] = [];
        for (let i = 0; i < PICKS_PER_CATEGORY; i++) perKind.forEach((list) => list[i] && mixed.push(list[i]));
        setPicks(mixed);
        setStatus("ready");
      })
      .catch(() => alive && setStatus("error"));
    return () => {
      alive = false;
    };
  }, [key, attempt]);

  const retry = useCallback(() => {
    setStatus("loading");
    setAttempt((n) => n + 1);
  }, []);

  return { status, counts, picks, retry };
}
