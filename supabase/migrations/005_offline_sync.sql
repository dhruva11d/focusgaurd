-- FocusGuard offline sync: each personal session carries a client-generated
-- id, so a retried upload can never create a second copy of the same session.
--
-- Run once in the Supabase SQL Editor, after 004_device_tokens.sql.

alter table public.personal_sessions
  add column if not exists client_id text;

create unique index if not exists personal_sessions_client_id_key
  on public.personal_sessions (client_id);
