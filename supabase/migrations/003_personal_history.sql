-- FocusGuard Phase 2: personal session history lives on the server, per
-- account, instead of on the device.
--
-- Run once in the Supabase SQL Editor, after 002_accounts.sql.

create table public.personal_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  started_at timestamptz not null,
  total_seconds integer not null check (total_seconds >= 0),
  focused_seconds integer not null check (focused_seconds >= 0),
  outcome text not null check (outcome in ('completed', 'cancelled')),
  violation_count integer not null default 0 check (violation_count >= 0),
  call_exemption_count integer not null default 0 check (call_exemption_count >= 0),
  created_at timestamptz not null default now()
);

create index personal_sessions_user_started_idx
  on public.personal_sessions (user_id, started_at);

alter table public.personal_sessions enable row level security;

-- A record is written once when a session ends and never edited, so there
-- is deliberately no UPDATE policy. Deleting an account cascades here.
create policy "users read their own personal sessions"
  on public.personal_sessions for select
  to authenticated
  using (user_id = auth.uid());

create policy "users add their own personal sessions"
  on public.personal_sessions for insert
  to authenticated
  with check (user_id = auth.uid());
