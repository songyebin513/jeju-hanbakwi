"use client";

// 방문객 본인 Gemini 키. 무료 3번을 다 쓴 뒤 챗봇에 쓸 키를 이 탭(sessionStorage)에만 둡니다.
// 왜 localStorage 가 아닌가: localStorage 는 브라우저를 껐다 켜도 평문으로 계속 남아, 공용 PC 나 XSS 에서 키가 새기 쉽습니다.
// sessionStorage 는 새로 고침해도 남지만 탭을 닫으면 지워집니다.
// 서버에는 저장하지 않고, 물을 때마다 X-Gemini-Key 헤더로 보냅니다(서버도 저장하지 않음).
// 사생활 모드 등으로 저장소를 못 쓰면 이 화면의 메모리에만 둡니다(새로 고침하면 사라짐).
import { useCallback, useSyncExternalStore } from "react";

const STORAGE_KEY = "jeju-hanbakwi.gemini-key";
const listeners = new Set<() => void>();
let memoryKey = "";

// 예전 버전이 localStorage 에 남긴 키를 한 번 지웁니다. (옮기지 않음 — 오래 남기지 않는 것이 목적)
if (typeof window !== "undefined") {
  try {
    window.localStorage.removeItem(STORAGE_KEY);
  } catch {
    /* 저장소를 못 쓰면 지울 것도 없습니다 */
  }
}

function read(): string {
  try {
    return window.sessionStorage.getItem(STORAGE_KEY) ?? memoryKey;
  } catch {
    return memoryKey;
  }
}

// 다른 탭에서 바꾼 것(storage 이벤트)과 이 탭에서 바꾼 것(listeners) 모두 화면에 알립니다.
function subscribe(onChange: () => void) {
  listeners.add(onChange);
  window.addEventListener("storage", onChange);
  return () => {
    listeners.delete(onChange);
    window.removeEventListener("storage", onChange);
  };
}

/** 키 저장. "" 이면 지웁니다. 훅 밖(로그아웃)에서도 부를 수 있게 함수로 둡니다. */
function saveOwnKey(next: string) {
  memoryKey = next;
  try {
    if (next) window.sessionStorage.setItem(STORAGE_KEY, next);
    else window.sessionStorage.removeItem(STORAGE_KEY);
  } catch {
    /* 저장소를 못 쓰면 메모리에만 둡니다 */
  }
  listeners.forEach((notify) => notify());
}

/** 로그아웃할 때 이 탭의 본인 키를 지웁니다. (같은 PC 로 다음 사람이 로그인해 앞사람 키로 묻지 않게) */
export function forgetOwnKey() {
  saveOwnKey("");
}

export function useOwnKey() {
  // 서버에서 그릴 때는 키를 모르므로 "" (화면이 뜬 뒤 브라우저 값으로 바뀜)
  const key = useSyncExternalStore(subscribe, read, () => "");

  /** 키 저장. "" 이면 지웁니다. */
  const save = useCallback((next: string) => saveOwnKey(next), []);

  return { key, save };
}
