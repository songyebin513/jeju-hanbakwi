// 종류 소개 격자: 큰 제목 아래 3열로 종류 이름 · 개수 · 한 줄 설명.
// 누르면 그 종류로 거르고 목록으로 올라갑니다.
import { CATEGORY_TEXT } from "@/lib/brand";
import { SHOP_CATEGORIES } from "@/lib/shops";
import { CATEGORY_ICON } from "@/components/shop/shopStyle";

type Props = { counts: Record<string, number>; onPick: (category: string) => void };

export function CategoryGrid({ counts, onPick }: Props) {
  // "전체" 는 소개할 내용이 없어 뺍니다
  const names = SHOP_CATEGORIES.filter((name) => name !== "전체");
  return (
    <div className="space-y-10">
      <div className="space-y-2">
        <h2 className="text-3xl font-black tracking-tight md:text-5xl">{CATEGORY_TEXT.title}</h2>
        <p className="text-muted">{CATEGORY_TEXT.hint}</p>
      </div>
      <ul className="grid gap-x-8 gap-y-2 sm:grid-cols-2 lg:grid-cols-3">
        {names.map((name) => {
          const Icon = CATEGORY_ICON[name];
          return (
            <li key={name}>
              <button type="button" onClick={() => onPick(name)} className="group w-full space-y-2 border-t border-ink/20 py-5 text-left">
                <span className="flex items-center gap-2 text-lg font-black group-hover:text-primary">
                  <Icon size={20} aria-hidden="true" />
                  {name}
                  <span className="text-sm font-normal text-muted">{counts[name] ?? 0}곳</span>
                </span>
                <span className="block break-keep text-sm leading-6 text-muted">{CATEGORY_TEXT.items[name]}</span>
              </button>
            </li>
          );
        })}
      </ul>
    </div>
  );
}
