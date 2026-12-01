// 자주 묻는 질문: 왼쪽 제목, 오른쪽 펼쳐 보기 목록.
// 브라우저 기본 <details> 를 써서 자바스크립트 없이 열고 닫힙니다(키보드로도 동작).
import { Plus } from "lucide-react";
import { FAQ_TEXT } from "@/lib/brand";

export function FaqSection() {
  return (
    <div className="grid gap-8 md:grid-cols-[1fr_2fr] md:gap-12">
      <h2 className="text-3xl font-black tracking-tight md:text-5xl">{FAQ_TEXT.title}</h2>
      <div className="divide-y divide-ink/15 border-y border-ink/15">
        {FAQ_TEXT.items.map((item) => (
          <details key={item.q} className="group">
            <summary className="flex cursor-pointer list-none items-center justify-between gap-4 py-4 font-semibold [&::-webkit-details-marker]:hidden">
              {item.q}
              <Plus size={18} className="shrink-0 transition-transform group-open:rotate-45" aria-hidden="true" />
            </summary>
            <p className="break-keep pb-4 text-sm leading-6 text-muted">{item.a}</p>
          </details>
        ))}
      </div>
    </div>
  );
}
