-- 009_chat_usage.sql — 챗봇 사용 기록 (무료 3번 · 1분에 5번 제한)
-- Supabase 대시보드 > SQL Editor 에서 008 다음에 실행합니다. (여러 번 실행해도 안전)
--
-- 챗봇에 한 번 물을 때마다 한 줄. 대화 내용은 적지 않고 "누가 · 언제 · 무료(서버 키)였는지"만 적습니다.
-- free = true : 서버의 Gemini 키로 AI 가 답한 번. 사람마다 3번까지입니다.
-- free = false: 본인 키로 물었거나 규칙 방식으로 답한 번. 1분에 5번 제한을 세는 데만 씁니다.

create table if not exists public.chat_usage (
  id          bigint generated always as identity primary key,
  user_id     uuid not null references auth.users (id) on delete cascade,
  free        boolean not null default false,
  created_at  timestamptz not null default now()
);

create index if not exists chat_usage_user_idx on public.chat_usage (user_id, created_at desc);

-- 화면(공개 키)은 읽고 쓸 수 없고, 비밀 키를 가진 우리 서버만 씁니다. (001 의 찜 · 일정과 같음)
alter table public.chat_usage enable row level security;
revoke all on public.chat_usage from anon, authenticated;
grant  all on public.chat_usage to service_role;
