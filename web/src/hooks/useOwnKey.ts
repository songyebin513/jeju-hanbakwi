"use client";

// 방문객 본인 Gemini 키. 무료 3번을 다 쓴 뒤 챗봇에 쓸 키를 이 브라우저(localStorage)에만 둡니다.
// 서버에는 저장하지 않고, 물을 때마다 X-Gemini-Key 헤더로 보냅니다(서버도 저장하지 않음).
// 사생활 모드 등으로 localStorage 를 못 쓰면 이 화면의 메모리에만 둡니다(새로 고침하면 사라짐).
import { useCallback, useSyncExternalStore } from "react";

const STORAGE_KEY = "jeju-hanbakwi.gemini-key";
const listeners = new Set<() => void>();
let memoryKey = "";

function read(): string {
  try {
    return window.localStorage.getItem(STORAGE_KEY) ?? memoryKey;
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

export function useOwnKey() {
  // 서버에서 그릴 때는 키를 모르므로 "" (화면이 뜬 뒤 브라우저 값으로 바뀜)
  const key = useSyncExternalStore(subscribe, read, () => "");

  /** 키 저장. "" 이면 지웁니다. */
  const save = useCallback((next: string) => {
    memoryKey = next;
    try {
      if (next) window.localStorage.setItem(STORAGE_KEY, next);
      else window.localStorage.removeItem(STORAGE_KEY);
    } catch {
      /* 저장소를 못 쓰면 메모리에만 둡니다 */
    }
    listeners.forEach((notify) => notify());
  }, []);

  return { key, save };
}
