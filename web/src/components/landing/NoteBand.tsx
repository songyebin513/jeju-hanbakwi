// 짙은 띠: 왼쪽 큰 제목, 오른쪽 설명 두 칸.
// 예시 데이터라는 점을 크게 밝혀 실제 가게로 오해하지 않게 합니다.
import { NOTE_BAND_TEXT } from "@/lib/brand";

export function NoteBand() {
  return (
    <div className="grid gap-6 md:grid-cols-2 md:gap-12">
      <h2 className="break-keep text-3xl font-black leading-tight tracking-tight md:text-5xl">{NOTE_BAND_TEXT.title}</h2>
      <p className="break-keep leading-7 text-sand/80 md:text-lg">{NOTE_BAND_TEXT.body}</p>
    </div>
  );
}
