// 가게 카드: 위쪽은 분위기 사진(없으면 분위기 색 판) 위에 "진열대"처럼 파는 물건 이름표를 쌓아 두고,
// 아래쪽은 이름 · 종류 · 지역 · 한 줄 소개 · 분위기 낱말. 사진으로 느낌을, 이름표로 파는 것을 전합니다.
import Image from "next/image";
import type { Shop } from "@/lib/shops";
import { CATEGORY_ICON, MOOD_STYLE } from "./shopStyle";

export function ShopCard({ shop, onOpen }: { shop: Shop; onOpen: (id: string) => void }) {
  const style = MOOD_STYLE[shop.mood];
  const Icon = CATEGORY_ICON[shop.category];

  return (
    <button
      type="button"
      onClick={() => onOpen(shop.id)}
      className="group flex h-full flex-col overflow-hidden rounded-hero bg-surface text-left shadow-sm ring-1 ring-line transition-shadow hover:shadow-md"
    >
      <div className={`relative h-44 overflow-hidden p-4 ${style.panel}`}>
        {shop.photo ? (
          <>
            <Image
              src={shop.photo.src}
              alt={shop.photo.alt}
              fill
              sizes="(min-width: 1280px) 30vw, (min-width: 640px) 45vw, 100vw"
              className="object-cover transition-transform duration-300 group-hover:scale-105"
            />
            {/* 사진 위 이름표가 잘 읽히도록 아래쪽을 살짝 어둡게 */}
            <span className="absolute inset-0 bg-gradient-to-t from-ink/50 via-transparent to-transparent" aria-hidden="true" />
            <span className={`absolute right-3 top-3 flex size-9 items-center justify-center rounded-full bg-surface/85 ${style.ink}`}>
              <Icon size={18} strokeWidth={1.8} aria-hidden="true" />
            </span>
          </>
        ) : (
          <span className={`absolute -right-4 -top-4 flex size-28 items-center justify-center rounded-full bg-surface/50 ${style.ink}`}>
            <Icon size={40} strokeWidth={1.6} aria-hidden="true" />
          </span>
        )}
        <ul className="relative flex h-full flex-col justify-end gap-1.5" aria-label="파는 물건">
          {shop.items.slice(0, 3).map((item, index) => (
            <li
              key={item.name}
              // 이름표를 조금씩 비스듬히 놓아 진열대에 꽂힌 느낌을 줍니다
              className={`w-fit rounded-sm bg-sticker px-2.5 py-1 text-xs font-bold text-sticker-ink shadow-sm transition-transform group-hover:translate-x-1 ${
                index === 1 ? "ml-3 -rotate-1" : index === 2 ? "ml-1 rotate-1" : ""
              }`}
            >
              {item.name}
            </li>
          ))}
        </ul>
      </div>

      <div className="flex flex-1 flex-col gap-2 p-5">
        <p className="text-xs font-semibold text-muted">
          {shop.category} · {shop.area}
        </p>
        <h3 className="text-lg font-black tracking-tight group-hover:text-primary">{shop.name}</h3>
        <p className="break-keep text-sm text-muted">{shop.one_liner}</p>
        <div className="mt-auto flex flex-wrap gap-1.5 pt-2">
          {shop.keywords.map((word) => (
            <span key={word} className="rounded-lg bg-sand px-2 py-0.5 text-xs text-ink">
              #{word}
            </span>
          ))}
        </div>
      </div>
    </button>
  );
}
