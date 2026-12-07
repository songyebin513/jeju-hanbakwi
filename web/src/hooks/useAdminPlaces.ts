"use client";

// 관리자 가게 관리 화면(/admin)의 상태: 검색 · 종류 · 쪽 · 목록 · 저장 · 삭제.
// 서버가 관리자인지 판단합니다. 목록을 부른 응답이 403 이면 "관리자 아님"으로 봅니다(화면이 따로 판단하지 않음).
import { useCallback, useEffect, useRef, useState } from "react";
import type { PlacePayload } from "@/lib/admin";
import { adminDeletePlace, adminGetPlaces, adminSavePlace, ApiError, errorMessage } from "@/lib/api";
import type { Place } from "@/lib/places";

type Status = "loading" | "error" | "forbidden" | "ready";

const SEARCH_DELAY_MS = 300;
export const ADMIN_PAGE_SIZE = 20;

export function useAdminPlaces(token: string | null) {
  const [category, setCategory] = useState("전체");
  const [q, setQ] = useState("");
  const [searchQ, setSearchQ] = useState("");
  const [page, setPage] = useState(1);
  const [items, setItems] = useState<Place[]>([]);
  const [total, setTotal] = useState(0);
  const [status, setStatus] = useState<Status>("loading");
  const [error, setError] = useState("");
  const latest = useRef(0); // 가장 최근 요청의 응답만 씁니다

  useEffect(() => {
    const timer = setTimeout(() => {
      setSearchQ(q);
      setPage(1);
    }, SEARCH_DELAY_MS);
    return () => clearTimeout(timer);
  }, [q]);

  const load = useCallback(async () => {
    if (!token) return;
    const id = ++latest.current;
    setStatus("loading");
    try {
      const body = await adminGetPlaces(token, { category, area: "전체 지역", q: searchQ }, page);
      if (id !== latest.current) return;
      setItems(body.items);
      setTotal(body.total);
      setStatus("ready");
    } catch (e) {
      if (id !== latest.current) return;
      setError(errorMessage(e));
      setStatus(e instanceof ApiError && e.status === 403 ? "forbidden" : "error");
    }
  }, [token, category, searchQ, page]);

  useEffect(() => {
    // eslint-disable-next-line react-hooks/set-state-in-effect
    void load();
  }, [load]);

  /** 추가(id 없음) · 고치기(id 있음). 성공하면 목록을 다시 받습니다. 실패하면 오류를 던져 폼이 문구를 보여 줍니다. */
  const save = useCallback(
    async (payload: PlacePayload, id?: string) => {
      if (!token) return;
      await adminSavePlace(token, payload, id);
      await load();
    },
    [token, load],
  );

  const remove = useCallback(
    async (id: string) => {
      if (!token) return;
      await adminDeletePlace(token, id);
      // 마지막 쪽의 마지막 가게를 지우면 한 쪽 앞으로 갑니다
      if (items.length === 1 && page > 1) setPage(page - 1);
      else await load();
    },
    [token, load, items.length, page],
  );

  const pages = Math.max(1, Math.ceil(total / ADMIN_PAGE_SIZE));

  return {
    category,
    setCategory: (value: string) => {
      setCategory(value);
      setPage(1);
    },
    q,
    setQ,
    page,
    setPage,
    pages,
    items,
    total,
    status,
    error,
    retry: load,
    save,
    remove,
  };
}
