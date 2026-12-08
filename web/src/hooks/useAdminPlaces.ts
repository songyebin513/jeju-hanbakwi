"use client";

// 관리자 가게 관리 화면(/admin)의 상태: 검색 · 종류 · 쪽 · 목록 · 저장 · 숨김 · 사진.
// 서버가 관리자인지 판단합니다. 목록을 부른 응답이 403 이면 "관리자 아님"으로 봅니다(화면이 따로 판단하지 않음).
import { useCallback, useEffect, useRef, useState } from "react";
import type { PlacePayload } from "@/lib/admin";
import type { PhotoPayload } from "@/lib/adminPhoto";
import { adminGetPlaces, adminRemovePhoto, adminSavePlace, adminSetHidden, adminUploadPhoto, ApiError, errorMessage } from "@/lib/api";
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
      const body = await adminGetPlaces(token, { category, q: searchQ }, page);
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

  /** 가게를 숨기거나 다시 보이게 합니다(지우지 않음). 성공하면 목록을 다시 받습니다. */
  const setHidden = useCallback(
    async (id: string, hidden: boolean) => {
      if (!token) return;
      await adminSetHidden(token, id, hidden);
      await load();
    },
    [token, load],
  );

  /** 사진 올리기 · 바꾸기. 성공하면 목록을 다시 받습니다. 실패하면 오류를 던져 사진 판이 문구를 보여 줍니다. */
  const uploadPhoto = useCallback(
    async (id: string, payload: PhotoPayload) => {
      if (!token) return;
      await adminUploadPhoto(token, id, payload);
      await load();
    },
    [token, load],
  );

  /** 사진 빼기(가게는 그대로). */
  const removePhoto = useCallback(
    async (id: string) => {
      if (!token) return;
      await adminRemovePhoto(token, id);
      await load();
    },
    [token, load],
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
    setHidden,
    uploadPhoto,
    removePhoto,
  };
}
