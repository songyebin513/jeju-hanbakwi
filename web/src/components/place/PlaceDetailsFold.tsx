// 실제 가게 카드 안의 접었다 펴는 칸: 분위기 · 주로 파는 것(가격) · 머무는 시간 · 팁 · 출처.
// 실제 가게라 웹 자료를 요약한 것임을 항상 밝히고, 모은 날짜와 출처 링크를 함께 보여 줍니다.
// 상태가 필요 없도록 브라우저 기본 <details> 를 씁니다(키보드·화면 읽기 프로그램도 그대로 동작).
import { ChevronDown } from "lucide-react";
import { PLACE_TEXT } from "@/lib/brand";
import { koreanDate, type PlaceDetails } from "@/lib/places";

export function PlaceDetailsFold({ details }: { details: PlaceDetails }) {
  return (
    <details className="group rounded-card border border-line bg-sand/60 text-sm">
      <summary className="flex cursor-pointer list-none items-center justify-between px-3 py-2 font-semibold [&::-webkit-details-marker]:hidden">
        {PLACE_TEXT.detailsOpen}
        <ChevronDown size={16} className="transition-transform group-open:rotate-180" aria-hidden="true" />
      </summary>

      <div className="space-y-3 border-t border-line px-3 py-3">
        {details.atmosphere && <p className="break-keep leading-relaxed">{details.atmosphere}</p>}

        {details.items.length > 0 && (
          <div>
            <p className="mb-1 text-xs font-bold text-muted">{PLACE_TEXT.detailsItems}</p>
            <ul className="space-y-1">
              {details.items.map((item) => (
                <li key={item.name} className="flex flex-col break-keep">
                  <span>· {item.name}</span>
                  {item.price && <span className="pl-3 text-xs text-primary">{item.price}</span>}
                </li>
              ))}
            </ul>
          </div>
        )}

        {details.stay && (
          <p>
            <span className="text-xs font-bold text-muted">{PLACE_TEXT.detailsStay} </span>
            {details.stay}
          </p>
        )}
        {details.tip && (
          <p className="break-keep">
            <span className="text-xs font-bold text-muted">{PLACE_TEXT.detailsTip} </span>
            {details.tip}
          </p>
        )}
        {details.note && <p className="break-keep text-xs text-primary">※ {details.note}</p>}

        {/* 요약이라는 것 · 모은 날 · 출처: 실제 가게 정보를 오해하지 않게 항상 보여 줍니다 */}
        <div className="border-t border-line pt-2 text-[11px] text-muted">
          <p>{PLACE_TEXT.detailsSummaryNote(koreanDate(details.checked_at))}</p>
          <ul className="mt-1 space-y-0.5">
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
      </div>
    </details>
  );
}
