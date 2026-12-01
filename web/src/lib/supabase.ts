// 화면에서 Supabase 는 구글 로그인에만 씁니다. 테이블은 읽지 않고, 데이터는 늘 서버(lib/api.ts)에서 받습니다.
// 공개 키(anon)만 씁니다. 비밀 키(service_role)는 서버의 api/.env 에만 있습니다.
import { createClient, type SupabaseClient } from "@supabase/supabase-js";

const url = process.env.NEXT_PUBLIC_SUPABASE_URL ?? "";
const anonKey = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY ?? "";

// 값이 비어 있으면 null — 화면은 "로그인 준비 중" 을 보여 주고 죽지 않습니다.
export const supabase: SupabaseClient | null = url && anonKey ? createClient(url, anonKey) : null;
