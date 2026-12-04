// 개인정보 수집·이용 동의서 (읽기 전용). 동의 체크는 챗봇 화면(/chat)에서 로그인 직후에 받습니다.
import type { Metadata } from "next";
import { LegalDocument } from "@/components/legal/LegalDocument";
import { CONSENT_DOC } from "@/lib/legal";

export const metadata: Metadata = { title: CONSENT_DOC.title };

export default function ConsentPage() {
  return <LegalDocument doc={CONSENT_DOC} />;
}
