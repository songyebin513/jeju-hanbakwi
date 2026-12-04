-- 010_user_consents.sql — 개인정보 수집·이용 동의 기록
-- Supabase 대시보드 > SQL Editor 에서 009 다음에 실행합니다. (여러 번 실행해도 안전)
--
-- 사용자마다 "어느 버전의 문서에 · 언제 · 무엇에 동의했는지"를 적습니다.
-- 문서가 바뀌어 버전이 오르면 새 줄이 생기고, 이전 줄은 동의 이력으로 남습니다.
-- privacy   : 필수 동의(개인정보 수집·이용). 이 줄이 있다는 것은 항상 true 입니다.
-- marketing : 선택 동의(소식 안내 수신). 나중에 바꾸면 이 칸만 고칩니다.

create table if not exists public.user_consents (
  user_id     uuid not null references auth.users (id) on delete cascade,
  version     text not null,
  privacy     boolean not null default true,
  marketing   boolean not null default false,
  agreed_at   timestamptz not null default now(),
  primary key (user_id, version)
);

-- 화면(공개 키)은 읽고 쓸 수 없고, 비밀 키를 가진 우리 서버만 씁니다. (001 의 찜 · 일정과 같음)
alter table public.user_consents enable row level security;
revoke all on public.user_consents from anon, authenticated;
grant  all on public.user_consents to service_role;
