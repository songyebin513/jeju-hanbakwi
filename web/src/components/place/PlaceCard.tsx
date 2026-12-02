// 실제 가게 한 곳: [사진 또는 종류별 그림 판] → 종류 · 지역 → 이름 → 카카오맵 업종 → 주소 → "카카오맵에서 보기" 링크.
// 사진은 자유 이용 라이선스를 확인한 공개 사진만 쓰고(docs/photo-credits.md), 출처를 사진 바로 아래에 보여 줍니다.
// 사진이 없으면 종류별 색 판 + 아이콘을 그립니다(카카오맵 사진은 저작권 때문에 가져오지 않음 — placeStyle.ts).
import Image from "next/image";
import { ExternalLink, MapPin } from "lucide-react";
import { PLACE_TEXT } from "@/lib/brand";
import { shortAddress, type Place } from "@/lib/places";
import { PlaceDetailsFold } from "./PlaceDetailsFold";
import { PLACE_STYLE } from "./placeStyle";

export function PlaceCard({ place }: { place: Place }) {
  const style = PLACE_STYLE[place.category] ?? PLACE_STYLE.소품샵; // 모르는 종류가 와도 화면이 죽지 않게
  const Icon = style.icon;
  return (
    <article className="flex flex-col overflow-hidden rounded-card border border-line bg-surface">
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
          {/* 라이선스가 요구하는 표시: 찍은 사람 · 라이선스 · 원본 링크 */}
          <figcaption className="border-b border-line px-4 py-1.5 text-[11px] text-muted">
            {PLACE_TEXT.photoCredit}: {place.photo.credit} · {place.photo.license} ·{" "}
            <a href={place.photo.source_url} target="_blank" rel="noopener noreferrer" className="underline hover:text-primary">
              {PLACE_TEXT.photoSource}
            </a>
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
        </div>

        <h3 className="break-keep text-lg font-black leading-snug tracking-tight">{place.name}</h3>
        {place.kakao_category && <p className="text-xs text-muted">{place.kakao_category}</p>}
        {place.details?.one_liner && <p className="break-keep text-sm font-medium">{place.details.one_liner}</p>}

        <p className="flex items-start gap-1.5 break-keep text-sm">
          <MapPin size={15} className="mt-0.5 shrink-0 text-muted" aria-hidden="true" />
          {shortAddress(place.address)}
        </p>

        {place.details && <PlaceDetailsFold details={place.details} />}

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
      </div>
    </article>
  );
}
