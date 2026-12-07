"use client";

// 실제 가게 목록 화면(/places)의 상태: 종류 · 지역 · 검색어 · 받아 온 가게 · 불러오기 상태.
// 가게가 549곳이라 서버가 거르고 커서 방식으로 나눠 줍니다. 처음 요청은 cursor 없이 보내고, 응답의 next_cursor 를 들고 있다가
// "더 보기" 때 그대로 돌려보냅니다(next_cursor 가 null 이면 마지막이라 단추를 숨김). 조건이 바뀌면 목록과 cursor 를 버리고 처음부터 받습니다.
import { useCallback, useEffect, useRef, useState } from "react";
import { errorMessage, getPlaces } from "@/lib/api";
import { appendPlaces, hasMorePlaces, type Place } from "@/lib/places";

type Status = "loading" | "error" | "ready";

// 글자를 칠 때마다 서버를 부르지 않도록, 입력이 멈추고 이만큼 지나면 찾습니다.
const SEARCH_DELAY_MS = 300;

export function usePlaces() {
  const [category, setCategory] = useState("전체");
  const [area, setArea] = useState("전체 지역");
  const [q, setQ] = useState(""); // 입력창에 보이는 글자
  const [searchQ, setSearchQ] = useState(""); // 실제로 서버에 보내는 글자 (입력이 멈춘 뒤)

  const [items, setItems] = useState<Place[]>([]);
  const [total, setTotal] = useState(0);
  const [nextCursor, setNextCursor] = useState<string | null>(null); // 이어 받을 위치. null 이면 더 없음
  const [status, setStatus] = useState<Status>("loading");
  const [loadingMore, setLoadingMore] = useState(false);
  const [error, setError] = useState("");
  const [moreError, setMoreError] = useState("");

  // 조건을 빨리 바꾸면 예전 응답이 늦게 올 수 있습니다. 가장 최근 요청의 응답만 화면에 씁니다.
  const latest = useRef(0);
  // "더 보기" 를 빠르게 두 번 눌러도 요청은 한 번만: 화면이 다시 그려지기 전에도 바로 막으려고 state 가 아닌 ref 로 둡니다.
  const moreBusy = useRef(false);

  useEffect(() => {
    const timer = setTimeout(() => setSearchQ(q), SEARCH_DELAY_MS);
    return () => clearTimeout(timer);
  }, [q]);

  const loadFirst = useCallback(async () => {
    const id = ++latest.current;
    moreBusy.current = false; // 버려질 "더 보기" 가 새 목록의 단추를 막지 않게
    setLoadingMore(false);
    setStatus("loading");
    setMoreError("");
    setNextCursor(null); // 조건이 바뀌었으니 예전 cursor 는 버립니다
    try {
      const body = await getPlaces({ category, area, q: searchQ }, null); // 처음 요청은 cursor 없이
      if (id !== latest.current) return;
      setItems(body.items);
      setTotal(body.total);
      setNextCursor(body.next_cursor);
      setStatus("ready");
    } catch (e) {
      if (id !== latest.current) return;
      // 서버가 꺼져 있어도 화면이 죽지 않고 오류 상자와 "다시 시도" 를 보여 줍니다
      setError(errorMessage(e));
      setStatus("error");
    }
  }, [category, area, searchQ]);

  useEffect(() => {
    // 조건이 바뀌면 첫 쪽부터 다시 받습니다. 상태는 응답이 온 뒤에 바뀝니다.
    // eslint-disable-next-line react-hooks/set-state-in-effect
    void loadFirst();
  }, [loadFirst]);

  const loadMore = useCallback(async () => {
    if (moreBusy.current || !nextCursor) return; // 이미 받는 중이거나 마지막이면 아무것도 안 합니다
    moreBusy.current = true;
    const id = latest.current; // 더 보기 도중 조건이 바뀌면 이 응답은 버립니다
    setLoadingMore(true);
    setMoreError("");
    try {
      // 이어 받는 요청에도 처음과 같은 검색어 · 종류 · 지역을 붙입니다
      const body = await getPlaces({ category, area, q: searchQ }, nextCursor);
      if (id !== latest.current) return;
      setItems((prev) => appendPlaces(prev, body.items));
      setTotal(body.total);
      setNextCursor(body.next_cursor);
    } catch (e) {
      if (id === latest.current) setMoreError(errorMessage(e));
    } finally {
      if (id === latest.current) {
        moreBusy.current = false;
        setLoadingMore(false);
      }
    }
  }, [category, area, searchQ, nextCursor]);

  return {
    category,
    setCategory,
    area,
    setArea,
    q,
    setQ,
    reset: () => {
      setCategory("전체");
      setArea("전체 지역");
      setQ("");
      setSearchQ("");
    },
    // 지역 지도도 목록과 같은 조건(검색어는 입력이 멈춘 뒤의 값)으로 셉니다
    searchQ,
    status,
    error,
    retry: loadFirst,
    items,
    total,
    hasMore: hasMorePlaces(nextCursor),
    loadMore,
    loadingMore,
    moreError,
  };
}
