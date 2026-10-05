-- FocusGuard accounts (Phase 1): email/password sign-in, role chosen at
-- registration, only Hosts can create rooms.
--
-- Run once in the Supabase SQL Editor, after schema.sql. Before running it,
-- in the dashboard: Authentication → Sign In / Providers → Email → turn ON
-- "Confirm email", and turn OFF "Allow anonymous sign-ins".

alter table public.profiles
  add column if not exists role text not null default 'general'
  check (role in ('host', 'general'));

-- Profiles are created from sign-up metadata by a trigger, not by the app:
-- with email confirmation on, a brand-new user has no session yet, so a
-- client-side insert would fail RLS (auth.uid() is null).
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_role text := coalesce(new.raw_user_meta_data->>'role', 'general');
begin
  if v_role not in ('host', 'general') then
    v_role := 'general';
  end if;

  insert into public.profiles (id, display_name, role)
  values (
    new.id,
    coalesce(nullif(new.raw_user_meta_data->>'display_name', ''), 'Member'),
    v_role
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Role is chosen once at registration and never changes afterwards.
create or replace function public.prevent_role_change()
returns trigger
language plpgsql
as $$
begin
  if new.role is distinct from old.role then
    raise exception 'role is set at registration and cannot be changed';
  end if;
  return new;
end;
$$;

drop trigger if exists profiles_role_locked on public.profiles;
create trigger profiles_role_locked
  before update on public.profiles
  for each row execute function public.prevent_role_change();

-- Only hosts can create rooms. Replaces "a user can create a room they host".
drop policy if exists "a user can create a room they host" on public.rooms;
create policy "a host can create a room they host"
  on public.rooms for insert
  to authenticated
  with check (
    host_id = auth.uid()
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role = 'host'
    )
  );
