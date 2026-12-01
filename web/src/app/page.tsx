"use client";

// 첫 화면 = 소품샵 미리 보기. 한 장짜리 긴 화면을 가로 띠(섹션)로 나눴습니다.
// [큰 제목 + 검색창] → [거르기 + 가게 카드 격자] → [01·02·03 단계] → [종류 소개] → [예시 안내 짙은 띠] → [자주 묻는 질문]
// 화면은 조립만 하고, 상태·불러오기는 hooks/useShopBrowse, 서버 호출은 lib/api.ts, 계산은 lib/shops.ts 가 맡습니다.
// 불러오는 중 · 오류(서버 꺼짐) · 결과 없음 상태를 모두 보여 줍니다.
import { AlertCircle, Loader2 } from "lucide-react";
import { CategoryGrid } from "@/components/landing/CategoryGrid";
import { FaqSection } from "@/components/landing/FaqSection";
import { NoteBand } from "@/components/landing/NoteBand";
import { Section } from "@/components/landing/Section";
import { StepsSection } from "@/components/landing/StepsSection";
import { scrollToId } from "@/components/landing/scrollTo";
import { ShopCard } from "@/components/shop/ShopCard";
import { ShopFilterBar } from "@/components/shop/ShopFilterBar";
import { ShopHero } from "@/components/shop/ShopHero";
import { ShopSheet } from "@/components/shop/ShopSheet";
import { useShopBrowse } from "@/hooks/useShopBrowse";
import { LANDING_TEXT, SHOP_TEXT } from "@/lib/brand";

export default function HomePage() {
  const shop = useShopBrowse();

  return (
    <>
      <Section className="pb-12 pt-12 md:pb-16 md:pt-20">
        <ShopHero q={shop.q} onQ={shop.setQ} />
      </Section>

      <Section id="shops" className="space-y-6 pb-16 md:pb-24">
        <div className="flex items-baseline justify-between gap-4">
          <p className="text-sm text-muted">{LANDING_TEXT.gridCaption}</p>
          {shop.status === "ready" && <span className="shrink-0 text-sm font-bold">{shop.items.length}곳</span>}
        </div>

        <ShopFilterBar
          category={shop.category}
          counts={shop.counts}
          onCategory={shop.setCategory}
          area={shop.area}
          onArea={shop.setArea}
          moods={shop.moods}
          onToggleMood={shop.toggleMood}
        />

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
              className="mt-4 rounded-pill bg-ink px-5 py-2.5 text-sm font-semibold text-sand hover:bg-primary"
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
              className="mt-4 rounded-pill bg-ink px-5 py-2.5 text-sm font-semibold text-sand hover:bg-primary"
            >
              조건 모두 지우기
            </button>
          </div>
        ) : (
          <div className="grid gap-5 sm:grid-cols-2 lg:grid-cols-3">
            {shop.items.map((item) => (
              <ShopCard key={item.id} shop={item} onOpen={shop.open} />
            ))}
          </div>
        )}
      </Section>

      <Section tone="tile">
        <StepsSection />
      </Section>

      <Section>
        <CategoryGrid
          counts={shop.counts}
          onPick={(category) => {
            shop.setCategory(category);
            scrollToId("shops");
          }}
        />
      </Section>

      <Section tone="ink">
        <NoteBand />
      </Section>

      <Section tone="tile">
        <FaqSection />
      </Section>

      {shop.opened && <ShopSheet shop={shop.opened} onClose={shop.close} />}
    </>
  );
}
