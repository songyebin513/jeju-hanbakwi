import { describe, expect, it } from "vitest";
import { EMPTY_PHOTO_FORM, isUploadedPhoto, PHOTO_MAX_BYTES, photoPayload, stripDataUrl, validatePhoto } from "./adminPhoto";

const OK = { ...EMPTY_PHOTO_FORM, alt: "가게 앞모습", credit: "가게 주인", permission: true };
const JPG = { type: "image/jpeg", size: 1000 };

describe("validatePhoto", () => {
  it("맞으면 null", () => {
    expect(validatePhoto(JPG, OK)).toBeNull();
    expect(validatePhoto({ type: "image/webp", size: PHOTO_MAX_BYTES }, { ...OK, source: "self" })).toBeNull();
  });
  it("파일이 없거나 형식 · 크기가 맞지 않으면 문구", () => {
    expect(validatePhoto(null, OK)).toContain("골라");
    expect(validatePhoto({ type: "image/gif", size: 10 }, OK)).toContain("JPG");
    expect(validatePhoto({ type: "image/png", size: PHOTO_MAX_BYTES + 1 }, OK)).toContain("3MB");
  });
  it("설명 · 찍은 사람 · 허락 확인이 필요", () => {
    expect(validatePhoto(JPG, { ...OK, alt: "  " })).toContain("설명");
    expect(validatePhoto(JPG, { ...OK, alt: "가".repeat(101) })).toContain("100자");
    expect(validatePhoto(JPG, { ...OK, credit: "" })).toContain("찍은 사람");
    expect(validatePhoto(JPG, { ...OK, credit: "가".repeat(51) })).toContain("50자");
    expect(validatePhoto(JPG, { ...OK, permission: false })).toContain("허락");
  });
});

describe("보내는 값", () => {
  it("data URL 머리를 뗌", () => {
    expect(stripDataUrl("data:image/png;base64,QUJD")).toBe("QUJD");
    expect(stripDataUrl("QUJD")).toBe("QUJD");
  });
  it("앞뒤 빈칸을 지우고 형식을 붙임", () => {
    expect(photoPayload("QUJD", "image/png", { ...OK, alt: " 앞모습 ", credit: " 주인 " })).toEqual({
      alt: "앞모습", credit: "주인", source: "owner", permission: true, image_base64: "QUJD", content_type: "image/png",
    });
  });
  it("관리자가 올린 사진은 https 주소", () => {
    expect(isUploadedPhoto("https://x.supabase.co/storage/v1/object/public/place-photos/1/a.jpg")).toBe(true);
    expect(isUploadedPhoto("/place-photos/8229205.jpg")).toBe(false);
    expect(isUploadedPhoto(null)).toBe(false);
  });
});
