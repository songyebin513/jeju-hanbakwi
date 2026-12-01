"use client";

// 가게를 누르면 열리는 시트. 넓은 화면은 오른쪽에서, 좁은 화면은 아래에서 올라옵니다.
// 분위기 · 파는 것과 가격대 · 머무는 시간 · 팁을 보여 주고, 학습용 예시라는 안내를 항상 붙입니다.
import Image from "next/image";
import { useEffect } from "react";
import { Clock, Lightbulb, MapPin, X } from "lucide-react";
import { SHOP_TEXT } from "@/lib/brand";
import { SHOP_MOODS, type Shop } from "@/lib/shops";
import { CATEGORY_ICON, MOOD_STYLE } from "./shopStyle";

type Props = { shop: Shop; onClose: () => void };

export function ShopSheet({ shop, onClose }: Props) {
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

  const style = MOOD_STYLE[shop.mood];
  const Icon = CATEGORY_ICON[shop.category];
  const moodLabel = SHOP_MOODS.find((m) => m.mood === shop.mood)?.label ?? shop.mood;

  return (
    <div className="fixed inset-0 z-50 flex items-end bg-ink/40 md:items-stretch md:justify-end" onClick={onClose}>
      <aside
        role="dialog"
        aria-modal="true"
        aria-labelledby="shop-sheet-title"
        onClick={(event) => event.stopPropagation()}
        className="max-h-[90vh] w-full overflow-y-auto rounded-t-hero bg-surface md:m-3 md:max-h-none md:max-w-md md:rounded-hero"
      >
        <header className={`relative space-y-3 p-6 ${style.panel}`}>
          <button
            type="button"
            onClick={onClose}
            aria-label="닫기"
            className="absolute right-4 top-4 flex size-10 items-center justify-center rounded-pill bg-surface/70 text-ink hover:bg-surface"
          >
            <X size={20} />
          </button>
          <span className={`flex size-14 items-center justify-center rounded-2xl bg-surface/60 ${style.ink}`}>
            <Icon size={28} strokeWidth={1.6} aria-hidden="true" />
          </span>
          <div>
            <p className={`text-xs font-bold ${style.ink}`}>
              {shop.category} · {moodLabel}
            </p>
            <h2 id="shop-sheet-title" className="text-2xl font-extrabold">{shop.name}</h2>
            <p className="mt-1 flex items-center gap-1 text-sm text-ink/70">
              <MapPin size={14} aria-hidden="true" /> {shop.area}
            </p>
          </div>
        </header>

        {shop.photo && (
          <figure className="px-6 pt-6">
            <div className="relative aspect-[4/3] overflow-hidden rounded-2xl bg-tile">
              <Image src={shop.photo.src} alt={shop.photo.alt} fill sizes="(min-width: 768px) 420px, 100vw" className="object-cover" />
            </div>
            {/* 무료 사진이라도 누가 찍었는지와 원본을 밝혀 둡니다 */}
            <figcaption className="mt-1.5 text-xs text-muted">
              {SHOP_TEXT.photoCredit}: {shop.photo.credit} · {shop.photo.license} ·{" "}
              <a href={shop.photo.source_url} target="_blank" rel="noreferrer" className="underline hover:text-primary">
                원본 보기
              </a>
            </figcaption>
          </figure>
        )}

        <div className="space-y-6 p-6">
          <section className="space-y-2">
            <h3 className="text-sm font-bold text-muted">들어서면 이런 느낌</h3>
            <p className="break-keep leading-7">{shop.atmosphere}</p>
            <div className="flex flex-wrap gap-1.5">
              {shop.keywords.map((word) => (
                <span key={word} className={`rounded-lg px-2.5 py-1 text-xs font-semibold ${style.panel} ${style.ink}`}>
                  #{word}
                </span>
              ))}
            </div>
          </section>

          <section className="space-y-2">
            <h3 className="text-sm font-bold text-muted">이런 걸 팔아요</h3>
            <ul className="divide-y divide-line rounded-2xl border border-line">
              {shop.items.map((item) => (
                <li key={item.name} className="flex items-center justify-between gap-3 px-4 py-3 text-sm">
                  <span className="font-semibold">{item.name}</span>
                  <span className="shrink-0 text-muted">{item.price}</span>
                </li>
              ))}
            </ul>
          </section>

          <section className="grid gap-3 sm:grid-cols-2">
            <div className="rounded-2xl bg-sand p-4">
              <p className="flex items-center gap-1.5 text-xs font-bold text-muted">
                <Clock size={14} aria-hidden="true" /> 머무는 시간
              </p>
              <p className="mt-1 font-semibold">{shop.stay}</p>
            </div>
            <div className="rounded-2xl bg-sand p-4">
              <p className="flex items-center gap-1.5 text-xs font-bold text-muted">
                <Lightbulb size={14} aria-hidden="true" /> 알고 가면 좋아요
              </p>
              <p className="mt-1 break-keep text-sm">{shop.tip}</p>
            </div>
          </section>

          <p className="rounded-2xl bg-mood-canola p-4 text-xs leading-5 text-mood-canola-ink">{SHOP_TEXT.sampleNote}</p>
        </div>
      </aside>
    </div>
  );
}
