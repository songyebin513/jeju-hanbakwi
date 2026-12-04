"use client";

// 실제 가게 카드를 누르면 열리는 시트.
// 넓은 화면은 오른쪽에서, 좁은 화면은 아래에서 올라옵니다.
// [머리 판: 종류 그림 · 종류 · 업종 · 이름 · 주소] → [공개 사진] → 들어서면 이런 느낌 → 이런 걸 팔아요(가격)
// → 머무는 시간 · 알고 가면 좋아요 → 요약 안내와 출처 → 카카오맵에서 보기
// 실제 가게라 웹 자료를 요약한 것임을 항상 밝히고, 모은 날짜와 출처 링크를 함께 보여 줍니다.
import Image from "next/image";
import { useEffect } from "react";
import { Clock, ExternalLink, Lightbulb, MapPin, X } from "lucide-react";
import { PLACE_TEXT } from "@/lib/brand";
import { koreanDate, shortAddress, type Place } from "@/lib/places";
import { NearbyPlaces } from "./NearbyPlaces";
import { PlaceArt } from "./PlaceArt";
import { PLACE_STYLE } from "./placeStyle";

// onOpenPlace: "이 근처 다른 가게"를 눌렀을 때 그 가게로 시트를 바꿉니다.
type Props = { place: Place; onClose: () => void; onOpenPlace: (place: Place) => void };

export function PlaceSheet({ place, onClose, onOpenPlace }: Props) {
  // 시트가 떠 있는 동안 뒤 페이지 스크롤을 막고, Esc 로 닫히게 합니다
  useEffect(() => {
    const onKey = (event: KeyboardEvent) => event.key === "Escape" && onClose();
    window.addEventListener("keydown", onKey);
    const before = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    return () => {
      window.removeEventListener("keydown", onKey);
      document.body.style.overflow = before;
    };
  }, [onClose]);

  const style = PLACE_STYLE[place.category] ?? PLACE_STYLE.소품샵; // 모르는 종류가 와도 화면이 죽지 않게
  const details = place.details;

  return (
    <div className="fixed inset-0 z-50 flex items-end bg-ink/40 md:items-stretch md:justify-end" onClick={onClose}>
      <aside
        role="dialog"
        aria-modal="true"
        aria-labelledby="place-sheet-title"
        onClick={(event) => event.stopPropagation()}
        className="max-h-[90vh] w-full overflow-y-auto rounded-t-hero bg-surface md:m-3 md:max-h-none md:max-w-md md:rounded-hero"
      >
        <header className={`aura relative space-y-3 p-6 ${style.panel}`}>
          <button
            type="button"
            onClick={onClose}
            aria-label="닫기"
            className="absolute right-4 top-4 flex size-10 items-center justify-center rounded-pill bg-surface/70 text-ink hover:bg-surface"
          >
            <X size={20} />
          </button>
          {/* 빈 색 판만 있으면 허전해서, 종류별 반짝이는 그림을 가운데 크게 */}
          <div className="flex justify-center pt-2">
            <PlaceArt category={place.category} className="size-40 drop-shadow-sm" />
          </div>
          <div>
            <p className={`text-xs font-bold ${style.ink}`}>
              {place.category}
              {place.kakao_category && ` · ${place.kakao_category}`}
            </p>
            <h2 id="place-sheet-title" className="break-keep text-2xl font-extrabold">
              {place.name}
            </h2>
            <p className="mt-1 flex items-start gap-1 break-keep text-sm text-ink/70">
              <MapPin size={14} className="mt-0.5 shrink-0" aria-hidden="true" /> {shortAddress(place.address)}
            </p>
          </div>
        </header>

        {place.photo && (
          <figure className="px-6 pt-6">
            <div className="relative aspect-[4/3] overflow-hidden rounded-2xl bg-tile">
              <Image src={place.photo.src} alt={place.photo.alt} fill sizes="(min-width: 768px) 420px, 100vw" className="object-cover" />
            </div>
            {/* 라이선스가 요구하는 표시: 찍은 사람 · 라이선스 · 원본 링크 */}
            <figcaption className="mt-1.5 text-xs text-muted">
              {PLACE_TEXT.photoCredit}: {place.photo.credit} · {place.photo.license} ·{" "}
              <a href={place.photo.source_url} target="_blank" rel="noopener noreferrer" className="underline hover:text-primary">
                {PLACE_TEXT.photoSource}
              </a>
            </figcaption>
          </figure>
        )}

        <div className="space-y-6 p-6">
          {details ? (
            <>
              <section className="space-y-2">
                <h3 className="text-sm font-bold text-muted">{PLACE_TEXT.detailsAtmosphere}</h3>
                {details.one_liner && (
                  <span className={`inline-block rounded-lg px-2.5 py-1 text-xs font-semibold ${style.panel} ${style.ink}`}>
                    {details.one_liner}
                  </span>
                )}
                {details.atmosphere && <p className="break-keep leading-7">{details.atmosphere}</p>}
              </section>

              {details.items.length > 0 && (
                <section className="space-y-2">
                  <h3 className="text-sm font-bold text-muted">{PLACE_TEXT.detailsItems}</h3>
                  <ul className="divide-y divide-line rounded-2xl border border-line">
                    {details.items.map((item) => (
                      <li key={item.name} className="flex items-start justify-between gap-3 px-4 py-3 text-sm">
                        <span className="break-keep font-semibold">{item.name}</span>
                        {/* 가격에는 출처 · 시점이 붙어 길 수 있어 오른쪽 칸에서 줄바꿈합니다 */}
                        {item.price && <span className="max-w-[55%] shrink-0 break-keep text-right text-muted">{item.price}</span>}
                      </li>
                    ))}
                  </ul>
                </section>
              )}

              {(details.stay || details.tip) && (
                <section className={`grid gap-3 ${details.stay && details.tip ? "sm:grid-cols-2" : ""}`}>
                  {details.stay && (
                    <div className="rounded-2xl bg-sand p-4">
                      <p className="flex items-center gap-1.5 text-xs font-bold text-muted">
                        <Clock size={14} aria-hidden="true" /> {PLACE_TEXT.detailsStay}
                      </p>
                      <p className="mt-1 break-keep font-semibold">{details.stay}</p>
                    </div>
                  )}
                  {details.tip && (
                    <div className="rounded-2xl bg-sand p-4">
                      <p className="flex items-center gap-1.5 text-xs font-bold text-muted">
                        <Lightbulb size={14} aria-hidden="true" /> {PLACE_TEXT.detailsTip}
                      </p>
                      <p className="mt-1 break-keep text-sm">{details.tip}</p>
                    </div>
                  )}
                </section>
              )}

              {details.note && <p className="break-keep text-xs text-primary">※ {details.note}</p>}

              {/* 요약이라는 것 · 모은 날 · 출처: 실제 가게 정보를 오해하지 않게 항상 보여 줍니다 */}
              <div className="rounded-2xl bg-mood-canola p-4 text-xs leading-5 text-mood-canola-ink">
                <p className="break-keep">{PLACE_TEXT.detailsSummaryNote(koreanDate(details.checked_at))}</p>
                <ul className="mt-2 space-y-0.5">
                  {details.sources.map((source) => (
                    <li key={source.url}>
                      <a href={source.url} target="_blank" rel="noopener noreferrer" className="underline hover:text-primary">
                        {source.title}
                      </a>
                      {source.date && ` (${source.date})`}
                    </li>
                  ))}
                </ul>
              </div>
            </>
          ) : (
            <p className="break-keep rounded-2xl bg-sand p-4 text-sm leading-6">{PLACE_TEXT.noDetails}</p>
          )}

          {place.kakao_url && (
            <a
              href={place.kakao_url}
              target="_blank"
              rel="noopener noreferrer"
              className="flex items-center justify-center gap-1.5 rounded-pill bg-primary px-5 py-3 text-sm font-semibold text-sand hover:bg-primary-dark"
            >
              {PLACE_TEXT.openMap}
              <ExternalLink size={14} aria-hidden="true" />
              <span className="sr-only">(새 창)</span>
            </a>
          )}

          <NearbyPlaces place={place} onOpen={onOpenPlace} />
        </div>
      </aside>
    </div>
  );
}
