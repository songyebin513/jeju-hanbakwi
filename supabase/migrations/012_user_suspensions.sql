-- 012_user_suspensions.sql — 사용자 이용 정지 기록 (관리자가 사용자를 지우는 대신 정지 · 해제합니다)
-- Supabase 대시보드 > SQL Editor 에서 011 다음에 실행합니다. (여러 번 실행해도 안전)
--
-- 정지된 사용자는 로그인은 되지만, 로그인이 필요한 서버 주소(챗봇 · 내 정보 등)가 403 으로 막힙니다.
-- 해제하면 이 줄을 지웁니다(사용자 계정 · 사용 기록 · 동의 기록은 그대로).
-- 서버(api)가 로그인 확인 때마다 이 표를 읽으므로, 이 SQL 을 먼저 실행한 뒤 서버를 새로 켜세요.

create table if not exists public.user_suspensions (
  user_id       uuid primary key references auth.users (id) on delete cascade,
  reason        text not null default '',
  suspended_at  timestamptz not null default now()
);

-- 화면(공개 키)은 읽고 쓸 수 없고, 비밀 키를 가진 우리 서버만 씁니다. (010 과 같음)
alter table public.user_suspensions enable row level security;
revoke all on public.user_suspensions from anon, authenticated;
grant  all on public.user_suspensions to service_role;
