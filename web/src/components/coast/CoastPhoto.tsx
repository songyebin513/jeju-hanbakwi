"use client";

// 해안 사진 한 장. 사진이 없거나 불러오지 못하면 바다색 그라데이션 + 아이콘(대체 그림)을 보여 줍니다.
// 부모 요소에 크기(aspect-*)와 relative 가 있어야 합니다.
import { useState } from "react";
import Image from "next/image";
import { Anchor, Waves } from "lucide-react";
import type { CoastSpot } from "@/lib/coast";

export function CoastPhoto({ spot, sizes }: { spot: CoastSpot; sizes: string }) {
  const [broken, setBroken] = useState(false);
  const Icon = spot.kind === "포구" ? Anchor : Waves;

  if (!spot.image || broken) {
    return (
      <div className="absolute inset-0 flex items-center justify-center bg-linear-to-br from-secondary/25 via-tile to-sand">
        <Icon size={36} className="text-secondary/70" aria-hidden="true" />
        <span className="sr-only">{spot.title} 사진 없음</span>
      </div>
    );
  }

  return (
    <Image
      src={spot.image}
      alt={`${spot.title} 풍경`}
      fill
      sizes={sizes}
      className="object-cover"
      onError={() => setBroken(true)}
    />
  );
}
