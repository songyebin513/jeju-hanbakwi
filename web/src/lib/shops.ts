// 소품샵 미리 보기 화면의 자료 모양과 거르기 함수입니다.
// 가게 목록은 서버(GET /shops)에서 받아 옵니다(lib/api.ts). 지금 DB 의 가게는 모두 학습용으로 지어낸 "가상의 가게"입니다.

export type ShopCategory = "소품샵" | "기념품샵" | "공방" | "책방·문구" | "전시";
/** 분위기. 화면에서는 분위기마다 globals.css 의 mood-* 색 토큰을 씁니다. */
export type ShopMood = "바다" | "귤빛" | "현무암" | "오름" | "유채";

export type Shop = {
  id: string;
  name: string;
  category: ShopCategory;
  area: string;
  mood: ShopMood;
  one_liner: string;
  atmosphere: string; // 들어서면 어떤 느낌인지
  keywords: string[];
  items: { name: string; price: string }[]; // 무엇을 파는지 (가격은 대강의 예시)
  stay: string; // 머무는 시간
  tip: string;
  /** 분위기를 보여 주는 사진. 저작권 걱정 없는 CC0 · 퍼블릭 도메인 사진만 씁니다 (docs/photo-credits.md) */
  photo?: ShopPhoto;
};

export type ShopPhoto = {
  src: string; // public/ 아래 경로, 예: /shops/shop-01.jpg
  alt: string;
  credit: string; // 찍은 사람
  license: string; // CC0 또는 퍼블릭 도메인
  source_url: string; // 원본 페이지
};

/** 왼쪽 레일(종류). "전체" 는 거르지 않음입니다. */
export const SHOP_CATEGORIES: ("전체" | ShopCategory)[] = ["전체", "소품샵", "기념품샵", "공방", "책방·문구", "전시"];
/** 두 번째 목록(지역) */
export const SHOP_AREAS = ["전체 지역", "제주시", "애월·한림", "구좌·성산", "서귀포·중문"];
/** 분위기 칩과 한 줄 설명 */
export const SHOP_MOODS: { mood: ShopMood; label: string }[] = [
  { mood: "바다", label: "바다 감성" },
  { mood: "귤빛", label: "귤빛 따뜻함" },
  { mood: "현무암", label: "현무암 빈티지" },
  { mood: "오름", label: "숲 · 오름 아늑함" },
  { mood: "유채", label: "유채 산뜻함" },
];

export type ShopQuery = { category?: string; area?: string; moods?: ShopMood[]; q?: string };

/**
 * 종류 · 지역 · 분위기(여러 개 고르면 그중 하나라도 맞으면) · 검색어로 가게를 거릅니다.
 * "전체" / "전체 지역" / 빈 목록은 거르지 않습니다.
 */
export function findShops(shops: Shop[], { category = "전체", area = "전체 지역", moods = [], q = "" }: ShopQuery = {}): Shop[] {
  const word = q.trim().toLowerCase();
  return shops.filter((shop) => {
    if (category !== "전체" && shop.category !== category) return false;
    if (area !== "전체 지역" && shop.area !== area) return false;
    if (moods.length > 0 && !moods.includes(shop.mood)) return false;
    if (word) {
      // 가게 이름 · 소개 · 분위기 낱말 · 파는 물건 이름에서 찾습니다 ("캔들" 로 찾으면 캔들 파는 가게)
      const text = [shop.name, shop.one_liner, ...shop.keywords, ...shop.items.map((item) => item.name)].join(" ").toLowerCase();
      if (!text.includes(word)) return false;
    }
    return true;
  });
}

/** 분위기 칩 하나를 켜고 끕니다 (여러 개 고를 수 있음). 원래 배열은 바꾸지 않습니다. */
export function toggleMood(moods: ShopMood[], mood: ShopMood): ShopMood[] {
  return moods.includes(mood) ? moods.filter((m) => m !== mood) : [...moods, mood];
}

/** 레일 아이콘 옆 숫자: 종류마다 몇 곳인지 ("전체" 포함) */
export function countByCategory(shops: Shop[]): Record<string, number> {
  const counts: Record<string, number> = { 전체: shops.length };
  for (const shop of shops) counts[shop.category] = (counts[shop.category] ?? 0) + 1;
  return counts;
}
