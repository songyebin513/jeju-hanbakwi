// 개인정보 처리방침 (읽기 전용). 로그인 없이 누구나 볼 수 있습니다.
import type { Metadata } from "next";
import { LegalDocument } from "@/components/legal/LegalDocument";
import { PRIVACY_POLICY } from "@/lib/legal";

export const metadata: Metadata = { title: PRIVACY_POLICY.title };

export default function PrivacyPage() {
  return <LegalDocument doc={PRIVACY_POLICY} />;
}
