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
    <button type="button" onClick={() => onOpen(place)} className="group flex h-full flex-col text-left">
      {place.photo ? (
        <figure>
          <div className={`relative aspect-[3/2] overflow-hidden ${style.panel}`}>
            <Image
              src={place.photo.src}
              alt={place.photo.alt}
              fill
              sizes="(min-width: 1280px) 25vw, (min-width: 640px) 45vw, 100vw"
              className="object-cover transition-transform duration-700 group-hover:scale-[1.03]"
            />
          </div>
          {/* 라이선스가 요구하는 표시: 찍은 사람 · 라이선스 (원본 링크는 시트에) */}
          <figcaption className="pt-1 text-[10px] text-muted">
            {PLACE_TEXT.photoCredit}: {place.photo.credit} · {place.photo.license}
          </figcaption>
        </figure>
      ) : (
        // 장식용 그림 판: 화면 읽기 프로그램은 건너뜁니다 (종류는 아래 글자로 읽힘)
        <div aria-hidden="true" className={`relative aspect-[3/2] overflow-hidden ${style.panel} ${style.ink}`}>
          {/* 바탕색 얇은 막 + 번짐(.card-sheen): 판 색을 파스텔톤으로 옅게 하고 번짐을 줌 */}
          <span className="card-sheen absolute inset-0 bg-surface/30" />
          <span className="absolute left-3 right-3 top-2 font-serif text-base italic leading-tight opacity-70 md:left-4 md:right-4 md:top-3 md:text-xl">{style.word}</span>
          <Icon
            size={48}
            strokeWidth={0.75}
            className="absolute left-1/2 top-1/2 -translate-x-1/2 -translate-y-1/2 opacity-60 transition-transform duration-500 group-hover:scale-110"
          />
          <span className="absolute bottom-2 left-3 text-[10px] text-ink/60 md:bottom-3 md:left-4">{PLACE_TEXT.noPhoto}</span>
        </div>
      )}

      <div className="flex flex-1 flex-col gap-1.5 border-b border-line pb-5 pt-3">
        <div className="eyebrow flex flex-wrap items-center gap-x-2 text-muted">
          <span className="text-primary">{place.category}</span>
          <span aria-hidden="true">—</span>
          <span>{place.area}</span>
          {/* 챗봇이 기준점(관광지 · 내 위치)에서 거리를 잰 경우에만 */}
          {place.distance_km != null && (
            <span className="ml-auto text-primary">{formatDistance(place.distance_km)}</span>
          )}
        </div>

        <h3 className="break-keep text-base font-bold leading-snug tracking-tight decoration-1 md:text-lg underline-offset-4 group-hover:text-primary group-hover:underline">
          {place.name}
        </h3>
        {place.kakao_category && <p className="text-xs text-muted">{place.kakao_category}</p>}
        {place.details?.one_liner && <p className="break-keep text-sm">{place.details.one_liner}</p>}

        <p className="mt-auto flex items-start gap-1.5 break-keep pt-1 text-xs text-muted">
          <MapPin size={13} className="mt-0.5 shrink-0" aria-hidden="true" />
          {shortAddress(place.address)}
        </p>
      </div>
    </button>
  );
}
