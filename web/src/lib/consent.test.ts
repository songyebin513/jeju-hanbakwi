import { afterEach, describe, expect, it, vi } from "vitest";
import { getConsent, putConsent } from "./api";
import { canAgree, chatGate } from "./consent";
import { CONSENT_DOC, CONSENT_ITEMS, LEGAL_NOTICE, LEGAL_VERSION, PLACEHOLDER, PRIVACY_POLICY, type LegalDoc } from "./legal";

afterEach(() => vi.unstubAllGlobals());

const allText = (doc: LegalDoc) =>
  doc.sections
    .flatMap((s) => [s.title, ...(s.body ?? []), ...(s.items ?? []), ...(s.table ? [...s.table.head, ...s.table.rows.flat()] : [])])
    .join("\n");

describe("chatGate: 챗봇 화면이 보여 줄 것", () => {
  it("로그인 전 · 확인 중 · 설정 문제", () => {
    expect(chatGate("signedOut", "idle")).toBe("login");
    expect(chatGate("checking", "idle")).toBe("checking");
    expect(chatGate("disabled", "idle")).toBe("authProblem");
    expect(chatGate("serverError", "idle")).toBe("authProblem");
  });

  it("로그인했어도 동의 전에는 챗봇을 쓸 수 없다", () => {
    expect(chatGate("signedIn", "needed")).toBe("consent");
    expect(chatGate("signedIn", "loading")).toBe("checking");
    expect(chatGate("signedIn", "idle")).toBe("checking");
    expect(chatGate("signedIn", "error")).toBe("consentError");
  });

  it("동의했을 때만 ready", () => {
    expect(chatGate("signedIn", "agreed")).toBe("ready");
    // 로그아웃 상태에 이전 동의가 남아 있어도 열리지 않는다
    expect(chatGate("signedOut", "agreed")).toBe("login");
  });
});

describe("canAgree: 필수 항목을 모두 체크해야 동의", () => {
  const required = CONSENT_ITEMS.filter((i) => i.required).map((i) => i.id);

  it("아무것도 체크하지 않으면 안 된다", () => {
    expect(canAgree(CONSENT_ITEMS, {})).toBe(false);
  });

  it("필수 중 하나만 체크해도 안 된다", () => {
    expect(canAgree(CONSENT_ITEMS, { [required[0]]: true })).toBe(false);
  });

  it("선택만 체크해도 안 된다", () => {
    expect(canAgree(CONSENT_ITEMS, { marketing: true })).toBe(false);
  });

  it("필수를 모두 체크하면 선택은 비워도 된다", () => {
    expect(canAgree(CONSENT_ITEMS, Object.fromEntries(required.map((id) => [id, true])))).toBe(true);
  });

  it("필수 항목 2개 · 선택 항목 1개", () => {
    expect(CONSENT_ITEMS.filter((i) => i.required)).toHaveLength(2);
    expect(CONSENT_ITEMS.filter((i) => !i.required)).toHaveLength(1);
  });
});

describe("문서 문구", () => {
  it("법률 검토 전 초안 안내가 있다", () => {
    expect(LEGAL_NOTICE).toContain("법률 검토 전 초안");
  });

  it("버전은 서버(api/services/consent.py)와 같은 날짜 모양", () => {
    expect(LEGAL_VERSION).toMatch(/^\d{4}-\d{2}-\d{2}(\.\d+)?$/);
  });

  it("처리방침에 수집 항목 · 목적 · 보유 기간 · 위탁 · 권리 · 문의처가 있다", () => {
    const text = allText(PRIVACY_POLICY);
    for (const word of ["이메일", "사용자 식별 번호", "챗봇 사용 기록", "이용 목적", "보유", "Supabase", "Gemini", "열람", "철회", "문의처"]) {
      expect(text).toContain(word);
    }
  });

  it("Gemini 키는 기기에만 저장하고 대화는 서버에 저장하지 않는다고 적었다", () => {
    const text = allText(PRIVACY_POLICY);
    expect(text).toContain("이용자의 기기");
    expect(text).toContain("우리 DB 에는 남기지 않습니다");
  });

  it("정해지지 않은 값은 자리표시자로 남아 있다 (추측해서 채우지 않음)", () => {
    const text = allText(PRIVACY_POLICY) + allText(CONSENT_DOC);
    expect(text).toContain('송예빈(이하 "운영자")');
    expect(text).toContain(PLACEHOLDER.officer);
    for (const v of [PLACEHOLDER.officer, PLACEHOLDER.supabaseRegion]) {
      expect(v.startsWith("[") && v.endsWith("]")).toBe(true);
    }
  });

  it("문의처는 정해진 이메일이 보이고, 시행일이 비어 있으면 깨진 문장 없이 버전만 보인다", () => {
    const text = allText(PRIVACY_POLICY) + allText(CONSENT_DOC);
    expect(text).toContain("문의처: songyebin513@gmail.com");
    expect(text).not.toContain("[문의 이메일");
    expect(PLACEHOLDER.effectiveDate).toBe("");
    expect(text).not.toContain("부터 적용합니다");
    expect(allText(PRIVACY_POLICY)).toContain(`문서 버전 ${LEGAL_VERSION}`);
  });

  it("동의서에 거부할 권리와 둘러보기는 그대로라는 것이 있다", () => {
    const text = allText(CONSENT_DOC);
    expect(text).toContain("거부");
    expect(text).toContain("가게 둘러보기");
  });
});

describe("동의 API", () => {
  it("getConsent 는 토큰을 Bearer 로 보낸다", async () => {
    const body = { version: LEGAL_VERSION, agreed: false, marketing: false, agreed_at: null };
    const fetchMock = vi.fn().mockResolvedValue(new Response(JSON.stringify(body)));
    vi.stubGlobal("fetch", fetchMock);
    expect(await getConsent("tok")).toEqual(body);
    const [url, init] = fetchMock.mock.calls[0];
    expect(String(url)).toContain("/me/consent");
    expect(init.headers.Authorization).toBe("Bearer tok");
    expect(init.method).toBeUndefined(); // GET
  });

  it("putConsent 는 PUT 으로 버전과 선택 동의만 보낸다 (사용자 ID 는 보내지 않음)", async () => {
    const fetchMock = vi.fn().mockResolvedValue(new Response(JSON.stringify({ version: LEGAL_VERSION, agreed: true, marketing: true, agreed_at: "x" })));
    vi.stubGlobal("fetch", fetchMock);
    await putConsent("tok", LEGAL_VERSION, true);
    const [, init] = fetchMock.mock.calls[0];
    expect(init.method).toBe("PUT");
    expect(JSON.parse(init.body)).toEqual({ version: LEGAL_VERSION, marketing: true });
    expect(init.headers.Authorization).toBe("Bearer tok");
  });

  it("버전이 다르면 서버의 409 문구를 그대로 오류로 낸다", async () => {
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(new Response(JSON.stringify({ detail: "문서가 바뀌었어요" }), { status: 409 })));
    const error = await putConsent("tok", "old", false).catch((e) => e);
    expect(error.status).toBe(409);
    expect(error.message).toBe("문서가 바뀌었어요");
  });
});
