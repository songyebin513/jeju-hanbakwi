// 실제 가게 한 곳: 종류 · 지역 → 이름 → 카카오맵 업종 → 주소 → "카카오맵에서 보기" 링크.
// 사진·분위기 설명이 없는 자료라 글자만으로 각진 카드 한 장을 만듭니다.
import { ExternalLink, MapPin } from "lucide-react";
import { CATEGORY_ICON } from "@/components/shop/shopStyle";
import { PLACE_TEXT } from "@/lib/brand";
import { shortAddress, type Place } from "@/lib/places";

export function PlaceCard({ place }: { place: Place }) {
  const Icon = CATEGORY_ICON[place.category];
  return (
    <article className="flex flex-col gap-2 rounded-card border border-line bg-surface p-4">
      <div className="flex flex-wrap items-center gap-2 text-xs">
        <span className="inline-flex items-center gap-1 rounded-pill bg-primary px-2.5 py-1 font-semibold text-sand">
          {Icon && <Icon size={13} aria-hidden="true" />}
          {place.category}
        </span>
        <span className="font-medium text-muted">{place.area}</span>
      </div>

      <h3 className="break-keep text-lg font-black leading-snug tracking-tight">{place.name}</h3>
      {place.kakao_category && <p className="text-xs text-muted">{place.kakao_category}</p>}

      <p className="flex items-start gap-1.5 break-keep text-sm">
        <MapPin size={15} className="mt-0.5 shrink-0 text-muted" aria-hidden="true" />
        {shortAddress(place.address)}
      </p>

      {place.kakao_url && (
        <a
          href={place.kakao_url}
          target="_blank"
          rel="noopener noreferrer"
          className="mt-auto inline-flex items-center gap-1 self-start pt-1 text-sm font-semibold text-secondary hover:underline"
        >
          {PLACE_TEXT.openMap}
          <ExternalLink size={14} aria-hidden="true" />
          <span className="sr-only">(새 창)</span>
        </a>
      )}
    </article>
  );
}
