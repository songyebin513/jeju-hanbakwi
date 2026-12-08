import { describe, expect, it } from "vitest";
import { adminPlacesQuery, EMPTY_FORM, formFromPlace, payloadFromForm, shortDate, validateForm } from "./admin";
import type { Place } from "./places";

const place: Place = {
  id: "1",
  name: "귤빛소품",
  category: "소품샵",
  area: "제주시 애월읍",
  kakao_category: "인테리어장식판매",
  address: "애월 1",
  kakao_url: "https://place.map.kakao.com/1",
  lat: 33.46,
  lng: 126.31,
  details: {
    one_liner: "한 줄", atmosphere: "조용", items: [{ name: "컵", price: "1만 원" }], stay: "", tip: "", note: "",
    checked_at: "2026-12-01", sources: [{ title: "글", url: "https://example.com", date: "2026-11" }],
  },
};

describe("validateForm", () => {
  it("이름이 비면 막는다", () => {
    expect(validateForm({ ...EMPTY_FORM, name: "  " })).toContain("이름");
  });
  it("좌표는 둘 다 있거나 둘 다 없어야 하고 범위 안이어야 한다", () => {
    expect(validateForm({ ...EMPTY_FORM, name: "a", lat: "33" })).toContain("둘 다");
    expect(validateForm({ ...EMPTY_FORM, name: "a", lat: "120", lng: "126" })).toContain("제주 밖");
    expect(validateForm({ ...EMPTY_FORM, name: "a", lat: "37.5", lng: "127" })).toContain("제주 밖"); // 서울
    expect(validateForm({ ...EMPTY_FORM, name: "a", lat: "33.114", lng: "126.267" })).toBe(""); // 마라도
    expect(validateForm({ ...EMPTY_FORM, name: "a", lat: "abc", lng: "126" })).toContain("위도");
    expect(validateForm({ ...EMPTY_FORM, name: "a", lat: "33.4", lng: "126.5" })).toBe("");
  });
  it("카카오맵 주소는 https 로 시작해야 한다 (서버와 같은 규칙)", () => {
    expect(validateForm({ ...EMPTY_FORM, name: "a", kakao_url: "javascript:x" })).toContain("https");
    expect(validateForm({ ...EMPTY_FORM, name: "a", kakao_url: "http://a.b" })).toContain("https");
    expect(validateForm({ ...EMPTY_FORM, name: "a", kakao_url: "https://a.b" })).toBe("");
  });
});

describe("payloadFromForm", () => {
  it("새 가게: 요약 칸이 모두 비면 details 는 null, 좌표 빈칸은 null", () => {
    const p = payloadFromForm({ ...EMPTY_FORM, name: " 새 가게 " });
    expect(p.name).toBe("새 가게");
    expect(p.details).toBeNull();
    expect(p.lat).toBeNull();
  });
  it("고치기: 화면에 없는 값(파는 것 · 출처 · 확인한 날 · 카카오 업종)을 이어 간다", () => {
    const p = payloadFromForm({ ...formFromPlace(place), atmosphere: "시끌벅적", lat: "33.5" }, place);
    expect(p.details?.atmosphere).toBe("시끌벅적");
    expect(p.details?.items).toEqual(place.details!.items);
    expect(p.details?.sources).toEqual(place.details!.sources);
    expect(p.details?.checked_at).toBe("2026-12-01");
    expect(p.kakao_category).toBe("인테리어장식판매");
    expect(p.lat).toBe(33.5);
  });
});

describe("shortDate", () => {
  it("날짜만 보여 주고 없으면 - 를 보여 준다", () => {
    expect(shortDate("2026-12-07T00:35:44+00:00")).toBe("2026-12-07");
    expect(shortDate(null)).toBe("-");
  });
});

describe("adminPlacesQuery", () => {
  it("관리자 목록은 번호 쪽 넘기기라 page 를 쓰고 size 는 20(서버 상한 50 이하)", () => {
    expect(adminPlacesQuery({ category: "전체", q: " " }, 1)).toBe("?page=1&size=20");
    expect(Object.fromEntries(new URLSearchParams(adminPlacesQuery({ category: "공방", q: " 귤 " }, 3)))).toEqual({ category: "공방", q: "귤", page: "3", size: "20" });
    expect(adminPlacesQuery({ category: "전체", q: "" }, 0)).toBe("?page=1&size=20");
  });
});
