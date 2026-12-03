"use client";

// 가게 시트 맨 아래 "이 근처 다른 가게": 이 가게에서 5km 안의 가게를 가까운 순으로 5곳.
// 누르면 시트가 그 가게로 바뀝니다. 불러오는 중 · 없음 · 좌표 없음 · 오류(다시 시도) 상태를 모두 보여 줍니다.
import { Loader2, Navigation } from "lucide-react";
import { useNearbyPlaces } from "@/hooks/useNearbyPlaces";
import { PLACE_TEXT } from "@/lib/brand";
import { formatDistance, type Place } from "@/lib/places";

export function NearbyPlaces({ place, onOpen }: { place: Place; onOpen: (place: Place) => void }) {
  const nearby = useNearbyPlaces(place);
  const hasCoords = place.lat != null && place.lng != null;

  return (
    <section className="space-y-2 border-t border-line pt-6" aria-labelledby="nearby-title">
      <h3 id="nearby-title" className="flex items-center gap-1.5 text-sm font-bold text-muted">
        <Navigation size={14} aria-hidden="true" /> {PLACE_TEXT.nearbyTitle}
      </h3>

      {!hasCoords ? (
        <p className="text-sm text-muted">{PLACE_TEXT.nearbyNoCoords}</p>
      ) : nearby.status === "loading" ? (
        <p role="status" className="flex items-center gap-2 text-sm text-muted">
          <Loader2 className="animate-spin" size={16} aria-hidden="true" /> {PLACE_TEXT.nearbyLoading}
        </p>
      ) : nearby.status === "error" ? (
        <div role="alert" className="flex flex-wrap items-center gap-2 text-sm">
          <span className="min-w-0 flex-1">
            <span className="font-bold">{PLACE_TEXT.nearbyError}</span> — {nearby.error}
          </span>
          <button type="button" onClick={nearby.retry} className="rounded-pill border border-line px-3 py-1 hover:bg-tile">
            {PLACE_TEXT.retry}
          </button>
        </div>
      ) : nearby.items.length === 0 ? (
        <p className="text-sm text-muted">{PLACE_TEXT.nearbyEmpty}</p>
      ) : (
        <>
          <ul className="divide-y divide-line rounded-2xl border border-line">
            {nearby.items.map((item) => (
              <li key={item.id}>
                <button
                  type="button"
                  onClick={() => onOpen(item)}
                  className="flex w-full items-center justify-between gap-3 px-4 py-3 text-left text-sm hover:bg-tile"
                >
                  <span className="min-w-0">
                    <span className="block break-keep font-semibold">{item.name}</span>
                    <span className="text-xs text-muted">{item.category}</span>
                  </span>
                  {item.distance_km != null && (
                    <span className="shrink-0 font-semibold text-primary">{formatDistance(item.distance_km)}</span>
                  )}
                </button>
              </li>
            ))}
          </ul>
          <p className="text-xs text-muted">
            {PLACE_TEXT.nearbyNote} {PLACE_TEXT.coordsCredit}
          </p>
        </>
      )}
    </section>
  );
}
