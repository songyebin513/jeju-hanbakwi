"use client";

// 챗봇의 "내 위치 쓰기": 브라우저에 지금 위치를 한 번 묻습니다(방문객이 버튼을 눌렀을 때만).
// 위치는 이 화면의 메모리에만 두고 저장하지 않습니다. 새로 고침하거나 끄면 사라집니다.
import { useCallback, useState } from "react";
import { CHAT_TEXT } from "@/lib/brand";
import type { ChatLocation } from "@/lib/chat";

type Status = "off" | "asking" | "on" | "error";

export function useMyLocation() {
  const [location, setLocation] = useState<ChatLocation | null>(null);
  const [status, setStatus] = useState<Status>("off");
  const [error, setError] = useState("");

  const turnOn = useCallback(() => {
    if (typeof navigator === "undefined" || !navigator.geolocation) {
      setError(CHAT_TEXT.locationUnsupported);
      setStatus("error");
      return;
    }
    setStatus("asking");
    navigator.geolocation.getCurrentPosition(
      (position) => {
        setLocation({ lat: position.coords.latitude, lng: position.coords.longitude });
        setStatus("on");
        setError("");
      },
      (e) => {
        // 1: 방문객이 거절함, 그 밖: 위치를 못 잡음 · 시간 초과
        setError(e.code === 1 ? CHAT_TEXT.locationDenied : CHAT_TEXT.locationFailed);
        setStatus("error");
      },
      { enableHighAccuracy: false, timeout: 10000, maximumAge: 60000 },
    );
  }, []);

  const turnOff = useCallback(() => {
    setLocation(null);
    setStatus("off");
    setError("");
  }, []);

  return { location, status, error, turnOn, turnOff };
}
