-- FocusGuard Phase 3: push tokens, so members can be notified when a
-- session starts.
--
-- Run once in the Supabase SQL Editor, after 003_personal_history.sql.

create table public.device_tokens (
  token text primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  platform text not null default 'android',
  updated_at timestamptz not null default now()
);

create index device_tokens_user_id_idx on public.device_tokens (user_id);

alter table public.device_tokens enable row level security;

-- The app never reads or writes this table directly. A phone can change
-- hands between accounts, so registration re-binds a token that already
-- belongs to someone else — something row policies can't allow, hence
-- the security definer function below.
create or replace function public.register_device_token(p_token text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'not signed in';
  end if;

  insert into public.device_tokens (token, user_id, updated_at)
  values (p_token, auth.uid(), now())
  on conflict (token) do update
    set user_id = excluded.user_id,
        updated_at = excluded.updated_at;
end;
$$;

create or replace function public.unregister_device_token(p_token text)
returns void
language sql
security definer
set search_path = public
as $$
  delete from public.device_tokens
  where token = p_token and user_id = auth.uid();
$$;

revoke all on function public.register_device_token(text) from public;
revoke all on function public.unregister_device_token(text) from public;
grant execute on function public.register_device_token(text) to authenticated;
grant execute on function public.unregister_device_token(text) to authenticated;
