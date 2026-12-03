// 실제 가게 한 곳: [사진 또는 종류별 그림 판] → 종류 · 지역 → 이름 → 카카오맵 업종 → 한 줄 소개 → 주소.
// 카드 전체가 버튼이고, 누르면 분위기 · 파는 것 · 가격 · 출처 · 카카오맵 링크가 담긴 시트(PlaceSheet)가 열립니다.
// 사진은 자유 이용 라이선스를 확인한 공개 사진만 쓰고(docs/photo-credits.md), 출처를 사진 바로 아래에 보여 줍니다
// (원본 링크는 버튼 안에 링크를 넣을 수 없어 시트에 둡니다).
// 사진이 없으면 종류별 색 판 + 아이콘을 그립니다(카카오맵 사진은 저작권 때문에 가져오지 않음 — placeStyle.ts).
import Image from "next/image";
import { MapPin } from "lucide-react";
import { PLACE_TEXT } from "@/lib/brand";
import { formatDistance, shortAddress, type Place } from "@/lib/places";
import { PLACE_STYLE } from "./placeStyle";

export function PlaceCard({ place, onOpen }: { place: Place; onOpen: (place: Place) => void }) {
  const style = PLACE_STYLE[place.category] ?? PLACE_STYLE.소품샵; // 모르는 종류가 와도 화면이 죽지 않게
  const Icon = style.icon;
  return (
    <button
      type="button"
      onClick={() => onOpen(place)}
      className="group flex h-full flex-col overflow-hidden rounded-card border border-line bg-surface text-left transition-shadow hover:shadow-md"
    >
      {place.photo ? (
        <figure>
          <div className={`relative h-40 ${style.panel}`}>
            <Image
              src={place.photo.src}
              alt={place.photo.alt}
              fill
              sizes="(min-width: 1280px) 30vw, (min-width: 640px) 45vw, 100vw"
              className="object-cover"
            />
          </div>
          {/* 라이선스가 요구하는 표시: 찍은 사람 · 라이선스 (원본 링크는 시트에) */}
          <figcaption className="border-b border-line px-4 py-1.5 text-[11px] text-muted">
            {PLACE_TEXT.photoCredit}: {place.photo.credit} · {place.photo.license}
          </figcaption>
        </figure>
      ) : (
        // 장식용 그림 판: 화면 읽기 프로그램은 건너뜁니다 (종류는 아래 글자로 읽힘)
        <div aria-hidden="true" className={`relative flex h-24 items-center justify-between px-4 ${style.panel} ${style.ink}`}>
          <span className="font-serif text-lg italic opacity-80">{style.word}</span>
          <Icon size={44} strokeWidth={1.5} className="-rotate-6" />
          <span className="absolute bottom-2 left-4 rounded-sm bg-sticker px-1.5 py-0.5 text-[10px] font-black text-sticker-ink">
            {PLACE_TEXT.noPhoto}
          </span>
        </div>
      )}

      <div className="flex flex-1 flex-col gap-2 p-4">
        <div className="flex flex-wrap items-center gap-2 text-xs">
          <span className="inline-flex items-center gap-1 rounded-pill bg-primary px-2.5 py-1 font-semibold text-sand">
            <Icon size={13} aria-hidden="true" />
            {place.category}
          </span>
          <span className="font-medium text-muted">{place.area}</span>
          {/* 챗봇이 기준점(관광지 · 내 위치)에서 거리를 잰 경우에만 */}
          {place.distance_km != null && (
            <span className="ml-auto font-semibold text-primary">{formatDistance(place.distance_km)}</span>
          )}
        </div>

        <h3 className="break-keep text-lg font-black leading-snug tracking-tight group-hover:text-primary">{place.name}</h3>
        {place.kakao_category && <p className="text-xs text-muted">{place.kakao_category}</p>}
        {place.details?.one_liner && <p className="break-keep text-sm font-medium">{place.details.one_liner}</p>}

        <p className="flex items-start gap-1.5 break-keep text-sm">
          <MapPin size={15} className="mt-0.5 shrink-0 text-muted" aria-hidden="true" />
          {shortAddress(place.address)}
        </p>
      </div>
    </button>
  );
}
