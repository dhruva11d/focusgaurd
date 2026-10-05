-- FocusGuard account deletion: a deleted account is disabled at once (see
-- the delete-account Edge Function), then permanently purged after a
-- 6-hour hold by a scheduled job.
--
-- Run once in the Supabase SQL Editor, after 005_offline_sync.sql.
-- Then enable the pg_cron extension (Database → Extensions) if it isn't on.

alter table public.profiles
  add column if not exists deleted_at timestamptz;

-- Deleting the auth user cascades to profiles, personal sessions, device
-- tokens, room memberships, hosted rooms, community sessions, and
-- participant rows (all foreign keys are on delete cascade).
--
-- Only accounts that are both marked deleted AND banned are purged. The
-- delete-account function bans last, so an account that was marked but
-- never finished deleting is still signed in and can retry, rather than
-- being purged half-done.
create or replace function public.purge_deleted_accounts()
returns integer
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  purged integer;
begin
  delete from auth.users
  where id in (
    select p.id
    from public.profiles p
    join auth.users u on u.id = p.id
    where p.deleted_at is not null
      and p.deleted_at < now() - interval '6 hours'
      and u.banned_until is not null
  );
  get diagnostics purged = row_count;
  return purged;
end;
$$;

revoke all on function public.purge_deleted_accounts() from public;

-- Runs every 30 minutes. Unscheduling first keeps this file safe to re-run.
do $$
begin
  perform cron.unschedule('purge-deleted-accounts');
exception when others then
  null;
end $$;

select cron.schedule(
  'purge-deleted-accounts',
  '*/30 * * * *',
  $$select public.purge_deleted_accounts();$$
);
