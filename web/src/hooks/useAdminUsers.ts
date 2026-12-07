"use client";

// 관리자 사용자 관리 화면(/admin/users)의 상태: 이메일 검색 · 정지된 사용자만 · 쪽 · 목록 · 정지/해제.
// 관리자인지는 서버가 정합니다. 목록 응답이 403 이면 "관리자 아님"으로 봅니다.
import { useCallback, useEffect, useRef, useState } from "react";
import type { AdminUser } from "@/lib/admin";
import { adminGetUsers, adminSetSuspension, ApiError, errorMessage } from "@/lib/api";

type Status = "loading" | "error" | "forbidden" | "ready";

const SEARCH_DELAY_MS = 300;
export const ADMIN_USER_PAGE_SIZE = 20;

export function useAdminUsers(token: string | null) {
  const [q, setQ] = useState("");
  const [searchQ, setSearchQ] = useState("");
  const [suspendedOnly, setSuspendedOnlyState] = useState(false);
  const [page, setPage] = useState(1);
  const [items, setItems] = useState<AdminUser[]>([]);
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
      const body = await adminGetUsers(token, searchQ, suspendedOnly, page);
      if (id !== latest.current) return;
      setItems(body.items);
      setTotal(body.total);
      setStatus("ready");
    } catch (e) {
      if (id !== latest.current) return;
      setError(errorMessage(e));
      setStatus(e instanceof ApiError && e.status === 403 ? "forbidden" : "error");
    }
  }, [token, searchQ, suspendedOnly, page]);

  useEffect(() => {
    // eslint-disable-next-line react-hooks/set-state-in-effect
    void load();
  }, [load]);

  /** 이용 정지(true) · 해제(false). 성공하면 목록을 다시 받습니다. 실패하면 오류를 던져 화면이 문구를 보여 줍니다. */
  const setSuspended = useCallback(
    async (id: string, suspended: boolean, reason = "") => {
      if (!token) return;
      await adminSetSuspension(token, id, suspended, reason);
      await load();
    },
    [token, load],
  );

  const pages = Math.max(1, Math.ceil(total / ADMIN_USER_PAGE_SIZE));

  return {
    q,
    setQ,
    suspendedOnly,
    setSuspendedOnly: (value: boolean) => {
      setSuspendedOnlyState(value);
      setPage(1);
    },
    page,
    setPage,
    pages,
    items,
    total,
    status,
    error,
    retry: load,
    setSuspended,
  };
}
