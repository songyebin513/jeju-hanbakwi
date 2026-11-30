"use client";

// 카드를 누르면 뜨는 미리 보기 창. 큰 사진 · 소개 · 태그 · 사진 출처 · 비슷한 곳.
// Esc 키나 바깥(어두운 곳)을 누르면 닫힙니다.
import { useEffect } from "react";
import { ExternalLink, MapPin, X } from "lucide-react";
import { COAST_SPOTS, similarSpots, type CoastSpot } from "@/lib/coast";
import { COAST_TEXT } from "@/lib/brand";
import { CoastPhoto } from "./CoastPhoto";

type Props = { spot: CoastSpot; onClose: () => void; onOpen: (id: string) => void };

export function CoastPreview({ spot, onClose, onOpen }: Props) {
  // 창이 떠 있는 동안 뒤 페이지가 스크롤되지 않게 하고, Esc 로 닫히게 합니다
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

  const similar = similarSpots(COAST_SPOTS, spot);
  const tagGroups = [
    { label: "즐길 거리", values: spot.enjoy },
    { label: "풍경", values: spot.scenery },
    { label: "가기 좋은 때", values: spot.time },
  ];

  return (
    <div
      className="fixed inset-0 z-50 flex items-end justify-center bg-ink/50 md:items-center md:p-6"
      onClick={onClose}
    >
      <div
        role="dialog"
        aria-modal="true"
        aria-labelledby="coast-preview-title"
        onClick={(event) => event.stopPropagation()}
        className="max-h-[92vh] w-full max-w-3xl overflow-y-auto rounded-t-card bg-surface md:rounded-card"
      >
        <div className="relative aspect-[16/10] bg-tile">
          <CoastPhoto spot={spot} sizes="(min-width: 768px) 768px, 100vw" />
          <button
            type="button"
            onClick={onClose}
            aria-label="닫기"
            className="absolute right-3 top-3 flex size-9 items-center justify-center rounded-pill bg-surface/90 text-ink shadow hover:bg-surface"
          >
            <X size={18} />
          </button>
        </div>

        <div className="space-y-5 p-5 md:p-7">
          <div className="space-y-1">
            <p className="text-xs font-semibold text-secondary">{spot.kind === "포구" ? "포구" : "해안 명소"} · {spot.area}</p>
            <h2 id="coast-preview-title" className="text-2xl font-extrabold">{spot.title}</h2>
            <p className="flex items-center gap-1 text-sm text-muted">
              <MapPin size={14} aria-hidden="true" /> {spot.address}
            </p>
          </div>

          <p className="leading-7">{spot.overview}</p>

          <dl className="grid gap-3 sm:grid-cols-3">
            {tagGroups.map((group) => (
              <div key={group.label} className="rounded-xl bg-sand p-3">
                <dt className="mb-1.5 text-xs text-muted">{group.label}</dt>
                <dd className="flex flex-wrap gap-1.5">
                  {group.values.map((value) => (
                    <span key={value} className="rounded-pill border border-line bg-surface px-2.5 py-0.5 text-xs font-medium">
                      {value}
                    </span>
                  ))}
                </dd>
              </div>
            ))}
          </dl>

          <p className="rounded-xl border border-line p-3 text-sm text-muted">
            {COAST_TEXT.officialNote}{" "}
            <a href={COAST_TEXT.officialUrl} target="_blank" rel="noreferrer" className="font-semibold text-secondary underline">
              비짓제주 열기
            </a>
          </p>

          {similar.length > 0 && (
            <section className="space-y-3">
              <h3 className="font-bold">비슷한 풍경</h3>
              <div className="grid grid-cols-3 gap-3">
                {similar.map((item) => (
                  <button key={item.id} type="button" onClick={() => onOpen(item.id)} className="group text-left">
                    <div className="relative aspect-[4/3] overflow-hidden rounded-xl bg-tile">
                      <CoastPhoto spot={item} sizes="200px" />
                    </div>
                    <p className="mt-1.5 truncate text-sm font-semibold group-hover:text-primary">{item.title}</p>
                  </button>
                ))}
              </div>
            </section>
          )}

          {spot.image_credit && spot.image_source_url && (
            <p className="text-xs text-muted">
              사진: {spot.image_credit}{" "}
              <a href={spot.image_source_url} target="_blank" rel="noreferrer" className="inline-flex items-center gap-0.5 underline">
                원본 <ExternalLink size={11} aria-hidden="true" />
              </a>
            </p>
          )}
        </div>
      </div>
    </div>
  );
}
