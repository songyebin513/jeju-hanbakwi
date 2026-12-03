"use client";

// 가게 시트의 "이 근처 다른 가게": 연 가게에서 가까운 가게를 받아 옵니다. 서버 호출은 lib/api.ts 가 맡습니다.
// 근처 목록이 실패해도 시트의 나머지는 그대로 보이게 상태를 따로 둡니다.
import { useCallback, useEffect, useRef, useState } from "react";
import { errorMessage, getNearbyPlaces } from "@/lib/api";
import type { Place } from "@/lib/places";

type Status = "loading" | "error" | "ready";

export function useNearbyPlaces(place: Place) {
  const [items, setItems] = useState<Place[]>([]);
  const [status, setStatus] = useState<Status>("loading");
  const [error, setError] = useState("");
  // 시트 안에서 다른 가게로 빨리 옮겨 가면 예전 응답이 늦게 올 수 있습니다. 가장 최근 요청만 씁니다.
  const latest = useRef(0);

  const load = useCallback(async () => {
    const id = ++latest.current;
    setStatus("loading");
    try {
      const body = await getNearbyPlaces(place);
      if (id !== latest.current) return;
      setItems(body.items);
      setStatus("ready");
    } catch (e) {
      if (id !== latest.current) return;
      setError(errorMessage(e));
      setStatus("error");
    }
  }, [place]);

  useEffect(() => {
    // 연 가게가 바뀌면 다시 받습니다. 상태는 응답이 온 뒤에 바뀝니다.
    // eslint-disable-next-line react-hooks/set-state-in-effect
    void load();
  }, [load]);

  return { items, status, error, retry: load };
}
