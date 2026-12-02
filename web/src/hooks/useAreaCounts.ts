"use client";

// 지역 지도의 상태: 목록과 같은 종류 · 검색어로 13개 지역의 가게 수를 받아 옵니다(지역은 거르지 않음).
// 지도가 실패해도 목록은 그대로 쓸 수 있게, 상태를 목록(usePlaces)과 따로 둡니다.
import { useCallback, useEffect, useRef, useState } from "react";
import { errorMessage, getAreaCounts, type AreaCount } from "@/lib/api";

type Status = "loading" | "error" | "ready";

export function useAreaCounts(category: string, q: string) {
  const [counts, setCounts] = useState<AreaCount[]>([]);
  const [status, setStatus] = useState<Status>("loading");
  const [error, setError] = useState("");
  // 조건을 빨리 바꾸면 예전 응답이 늦게 올 수 있습니다. 가장 최근 요청의 응답만 씁니다.
  const latest = useRef(0);

  const load = useCallback(async () => {
    const id = ++latest.current;
    setStatus("loading");
    try {
      const body = await getAreaCounts(category, q);
      if (id !== latest.current) return;
      setCounts(body.items);
      setStatus("ready");
    } catch (e) {
      if (id !== latest.current) return;
      setError(errorMessage(e));
      setStatus("error");
    }
  }, [category, q]);

  useEffect(() => {
    // 조건이 바뀌면 다시 셉니다. 상태는 응답이 온 뒤에 바뀝니다.
    // eslint-disable-next-line react-hooks/set-state-in-effect
    void load();
  }, [load]);

  return { counts, status, error, retry: load };
}
