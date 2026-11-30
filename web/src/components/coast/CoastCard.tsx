// 카드 한 장: 회색빛 판 위에 사진을 띄워 두고, 아래에 동그란 아이콘 · 이름 · 한 줄 소개.
import { Anchor, Waves } from "lucide-react";
import type { CoastSpot } from "@/lib/coast";
import { CoastPhoto } from "./CoastPhoto";

export function CoastCard({ spot, onOpen }: { spot: CoastSpot; onOpen: (id: string) => void }) {
  const Icon = spot.kind === "포구" ? Anchor : Waves;

  return (
    <button type="button" onClick={() => onOpen(spot.id)} className="group block w-full text-left">
      <div className="rounded-card bg-tile p-5 transition-colors group-hover:bg-line md:p-7">
        <div className="relative aspect-[4/3] overflow-hidden rounded-xl bg-surface shadow-sm transition-transform duration-300 group-hover:-translate-y-1 group-hover:shadow-md">
          <CoastPhoto spot={spot} sizes="(min-width: 1024px) 30vw, (min-width: 640px) 45vw, 90vw" />
        </div>
      </div>

      <div className="mt-3 flex items-start gap-3 px-1">
        <span className="flex size-9 shrink-0 items-center justify-center rounded-xl bg-ink text-white">
          <Icon size={18} aria-hidden="true" />
        </span>
        <span className="min-w-0">
          <span className="flex items-baseline gap-2">
            <span className="truncate font-bold">{spot.title}</span>
            <span className="shrink-0 text-xs text-muted">{spot.area}</span>
          </span>
          <span className="block truncate text-sm text-muted">{spot.one_liner}</span>
        </span>
      </div>
    </button>
  );
}
