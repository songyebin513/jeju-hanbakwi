"use client";

// 첫 화면 = 소품샵 미리 보기: [종류 레일] [지역 목록] [머리 영역 → 분위기 칩 → 가게 카드 격자] → (누르면) 옆 시트
// 화면은 조립만 하고, 상태·불러오기는 hooks/useShopBrowse, 서버 호출은 lib/api.ts, 계산은 lib/shops.ts 가 맡습니다.
// 불러오는 중 · 오류(서버 꺼짐) · 결과 없음 상태를 모두 보여 줍니다.
import { AlertCircle, Loader2 } from "lucide-react";
import { ShopAreaList } from "@/components/shop/ShopAreaList";
import { ShopCard } from "@/components/shop/ShopCard";
import { ShopHero } from "@/components/shop/ShopHero";
import { ShopMoodChips } from "@/components/shop/ShopMoodChips";
import { ShopRail } from "@/components/shop/ShopRail";
import { ShopSheet } from "@/components/shop/ShopSheet";
import { useShopBrowse } from "@/hooks/useShopBrowse";
import { SHOP_TEXT } from "@/lib/brand";

export default function HomePage() {
  const shop = useShopBrowse();

  return (
    <div className="flex flex-col gap-5 md:flex-row md:items-start md:gap-6">
      <ShopRail value={shop.category} counts={shop.counts} onChange={shop.setCategory} />

      <div className="flex min-w-0 flex-1 flex-col gap-5 lg:flex-row lg:items-start lg:gap-6">
        <div className="lg:w-44 lg:shrink-0">
          <ShopAreaList value={shop.area} onChange={shop.setArea} />
        </div>

        <div className="min-w-0 flex-1 space-y-8">
          <ShopHero q={shop.q} onQ={shop.setQ} />

          <section className="space-y-3">
            <div className="flex items-baseline justify-between">
              <h2 className="text-xl font-black tracking-tight">{SHOP_TEXT.moodTitle}</h2>
              {shop.status === "ready" && <span className="text-sm text-muted">{shop.items.length}곳</span>}
            </div>
            <ShopMoodChips selected={shop.moods} onToggle={shop.toggleMood} />
          </section>

          {shop.status === "loading" ? (
            <p role="status" className="flex items-center justify-center gap-2 py-16 text-muted">
              <Loader2 className="animate-spin" size={20} aria-hidden="true" />
              {SHOP_TEXT.loading}
            </p>
          ) : shop.status === "error" ? (
            <div role="alert" className="rounded-hero border border-line bg-surface px-6 py-14 text-center">
              <AlertCircle className="mx-auto text-primary" size={32} aria-hidden="true" />
              <p className="mt-2 font-bold">{SHOP_TEXT.errorTitle}</p>
              <p className="mt-1 text-sm text-muted">{shop.error}</p>
              <button
                type="button"
                onClick={shop.retry}
                className="mt-4 rounded-pill bg-primary px-5 py-2.5 text-sm font-semibold text-sand hover:bg-primary-dark"
              >
                {SHOP_TEXT.retry}
              </button>
            </div>
          ) : shop.items.length === 0 ? (
            <div className="rounded-hero border border-dashed border-line bg-surface px-6 py-14 text-center">
              <p className="font-bold">{SHOP_TEXT.emptyTitle}</p>
              <p className="mt-1 text-sm text-muted">{SHOP_TEXT.emptyHint}</p>
              <button
                type="button"
                onClick={shop.reset}
                className="mt-4 rounded-pill bg-primary px-5 py-2.5 text-sm font-semibold text-sand hover:bg-primary-dark"
              >
                조건 모두 지우기
              </button>
            </div>
          ) : (
            <div className="grid gap-5 sm:grid-cols-2 xl:grid-cols-3">
              {shop.items.map((item) => (
                <ShopCard key={item.id} shop={item} onOpen={shop.open} />
              ))}
            </div>
          )}

          <p className="text-center text-xs text-muted">{SHOP_TEXT.sampleNote}</p>
        </div>
      </div>

      {shop.opened && <ShopSheet shop={shop.opened} onClose={shop.close} />}
    </div>
  );
}
