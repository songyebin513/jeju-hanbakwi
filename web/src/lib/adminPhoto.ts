// 관리자 가게 사진 올리기의 계산(화면 없이 테스트). 서버(PUT /admin/places/{id}/photo)와 같은 규칙을 먼저 확인해
// 큰 파일을 보내기 전에 바로 알려 줍니다. 최종 확인은 서버가 한 번 더 합니다.

export const PHOTO_MAX_BYTES = 3 * 1024 * 1024; // 서버와 같은 3MB
export const PHOTO_TYPES = ["image/jpeg", "image/png", "image/webp"] as const;
export type PhotoType = (typeof PHOTO_TYPES)[number];
export type PhotoSource = "owner" | "self";

/** 입력 판의 칸 */
export type PhotoForm = { alt: string; credit: string; source: PhotoSource; permission: boolean };
export const EMPTY_PHOTO_FORM: PhotoForm = { alt: "", credit: "", source: "owner", permission: false };

/** 서버로 보내는 몸 (docs/api.md) */
export type PhotoPayload = PhotoForm & { image_base64: string; content_type: PhotoType };

/** 고른 파일과 칸을 확인합니다. 문제가 있으면 화면에 보일 문구, 없으면 null. */
export function validatePhoto(file: { type: string; size: number } | null, form: PhotoForm): string | null {
  if (!file) return "올릴 사진을 골라 주세요.";
  if (!(PHOTO_TYPES as readonly string[]).includes(file.type)) return "JPG · PNG · WEBP 사진만 올릴 수 있어요.";
  if (file.size > PHOTO_MAX_BYTES) return "사진은 3MB 이하만 올릴 수 있어요.";
  if (!form.alt.trim()) return "사진 설명을 적어 주세요. (예: 가게 앞모습)";
  if (form.alt.trim().length > 100) return "사진 설명은 100자 이하로 적어 주세요.";
  if (!form.credit.trim()) return "찍은 사람이나 가게 이름을 적어 주세요.";
  if (form.credit.trim().length > 50) return "찍은 사람은 50자 이하로 적어 주세요.";
  if (!form.permission) return "가게에 허락받았거나 직접 찍은 사진만 올릴 수 있어요. 확인 칸을 눌러 주세요.";
  return null;
}

/** FileReader 가 준 "data:image/png;base64,AAAA" 에서 머리를 떼고 base64 만 남깁니다. */
export function stripDataUrl(dataUrl: string): string {
  const comma = dataUrl.indexOf(",");
  return comma >= 0 ? dataUrl.slice(comma + 1) : dataUrl;
}

export function photoPayload(base64: string, type: PhotoType, form: PhotoForm): PhotoPayload {
  return { ...form, alt: form.alt.trim(), credit: form.credit.trim(), image_base64: base64, content_type: type };
}

/** 관리자가 올린 사진(서버 버킷, https 주소)인지. 공용 · TourAPI 사진은 웹 파일(/place-photos/…)입니다. */
export function isUploadedPhoto(src: string | undefined | null): boolean {
  return !!src && src.startsWith("https://");
}
