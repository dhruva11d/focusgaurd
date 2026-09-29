-- FocusGuard Community Mode — initial schema
-- Run this once in the Supabase SQL Editor (Project → SQL Editor → New query).
-- Identity: Supabase Anonymous Auth (no email/password) — every device gets a
-- real auth.uid() with zero login UI; `profiles` is created lazily the first
-- time someone creates or joins a room.
--
-- Safe to re-run: drops these five tables (and everything referencing them)
-- first, so an earlier partial/broken run doesn't block this one.

drop table if exists public.participant_sessions cascade;
drop table if exists public.community_sessions cascade;
drop table if exists public.room_members cascade;
drop table if exists public.rooms cascade;
drop table if exists public.profiles cascade;

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (char_length(display_name) between 1 and 40),
  created_at timestamptz not null default now()
);

create table public.rooms (
  id uuid primary key default gen_random_uuid(),
  code text not null unique check (code ~ '^[0-9]{6}$'),
  name text not null check (char_length(name) between 1 and 60),
  host_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'open' check (status in ('open', 'closed')),
  created_at timestamptz not null default now()
);

create index rooms_host_id_idx on public.rooms (host_id);

create table public.room_members (
  id uuid primary key default gen_random_uuid(),
  room_id uuid not null references public.rooms(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role text not null check (role in ('host', 'participant')),
  joined_at timestamptz not null default now(),
  left_at timestamptz,
  unique (room_id, user_id)
);

create index room_members_user_id_idx on public.room_members (user_id);

create table public.community_sessions (
  id uuid primary key default gen_random_uuid(),
  room_id uuid not null references public.rooms(id) on delete cascade,
  duration_seconds integer not null check (duration_seconds > 0),
  start_time timestamptz,
  end_time timestamptz,
  status text not null default 'waiting' check (status in ('waiting', 'active', 'completed', 'cancelled')),
  created_at timestamptz not null default now(),
  -- Ordering only, not exact duration — a host ending a session early is a
  -- real feature (spec Part 13/25), so end_time legitimately lands before
  -- start_time + duration_seconds.
  check (start_time is null or end_time is null or end_time > start_time)
);

create index community_sessions_room_id_idx on public.community_sessions (room_id);

create table public.participant_sessions (
  id uuid primary key default gen_random_uuid(),
  community_session_id uuid not null references public.community_sessions(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  state text not null default 'joined' check (
    state in ('joined', 'preparing', 'secured', 'focusing', 'violation', 'call_active', 'return_required', 'completed', 'left')
  ),
  joined_at timestamptz not null default now(),
  secured_at timestamptz,
  completed_at timestamptz,
  violation_count integer not null default 0 check (violation_count >= 0),
  unique (community_session_id, user_id)
);

create index participant_sessions_user_id_idx on public.participant_sessions (user_id);

-- ---------------------------------------------------------------------------
-- RLS helper functions.
--
-- `rooms`' SELECT policy needs to check "am I a member" (reads
-- room_members), and `room_members`' SELECT policy needs to check "am I
-- the host" (reads rooms) — evaluated naively as inline subqueries against
-- each other, Postgres detects the cycle and refuses with "infinite
-- recursion detected in policy" (42P17). `security definer` functions
-- break the cycle: the function body runs as its owner, bypassing RLS on
-- the table it reads internally, so checking membership/host-ness never
-- re-triggers the calling table's own policy. Every cross-table RLS check
-- below goes through one of these two, not an inline subquery, so this
-- can't silently regress as the schema grows.
-- ---------------------------------------------------------------------------

create or replace function public.is_room_host(p_room_id uuid, p_user_id uuid)
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select exists (
    select 1 from public.rooms r where r.id = p_room_id and r.host_id = p_user_id
  );
$$;

create or replace function public.is_room_member(p_room_id uuid, p_user_id uuid)
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select exists (
    select 1 from public.room_members m where m.room_id = p_room_id and m.user_id = p_user_id
  );
$$;

-- `room_members`' "join as participant" INSERT policy needs to check
-- "is the target room open" — an inline `exists (select 1 from
-- public.rooms ...)` subquery there is subject to `rooms`' own SELECT
-- policy (Postgres doesn't exempt a policy's own subqueries from other
-- tables' RLS), so once that policy stops broadly exposing open rooms
-- (Phase 12: no more room *listing*, only lookup-by-code), a prospective
-- participant who isn't a member yet would no longer be able to see the
-- room well enough for that inline check to pass — breaking "Join Room"
-- entirely. Same fix as `is_room_host`/`is_room_member` above: a
-- `security definer` function makes this check independent of the
-- caller's own visibility into `rooms`.
create or replace function public.is_room_open(p_room_id uuid)
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select exists (
    select 1 from public.rooms r where r.id = p_room_id and r.status = 'open'
  );
$$;

-- The *only* way a room is discoverable before joining it (Phase 12,
-- replacing the old "any open room is readable" SELECT policy below):
-- exact code match, at most one row — never a listing. `security
-- definer` so it works precisely because the caller has no other RLS
-- visibility into `rooms` yet.
create or replace function public.find_room_by_code(p_code text)
returns setof public.rooms
language sql
security definer
set search_path = public
stable
as $$
  select * from public.rooms where code = p_code and status = 'open';
$$;

grant execute on function public.is_room_host(uuid, uuid) to authenticated;
grant execute on function public.is_room_member(uuid, uuid) to authenticated;
grant execute on function public.is_room_open(uuid) to authenticated;
grant execute on function public.find_room_by_code(text) to authenticated;

-- ---------------------------------------------------------------------------
-- Row Level Security — enforced in Postgres, not trusted to the Flutter UI.
-- Every policy explicitly targets `authenticated`; anonymous-auth sign-ins
-- carry that role once signed in, so this never blocks a real user — it
-- just keeps a wholly unauthenticated request from matching by accident.
-- ---------------------------------------------------------------------------

alter table public.profiles enable row level security;
alter table public.rooms enable row level security;
alter table public.room_members enable row level security;
alter table public.community_sessions enable row level security;
alter table public.participant_sessions enable row level security;

-- profiles
create policy "profiles are readable by any signed-in user"
  on public.profiles for select
  to authenticated
  using (true);

create policy "users create their own profile"
  on public.profiles for insert
  to authenticated
  with check (auth.uid() = id);

create policy "users update their own profile"
  on public.profiles for update
  to authenticated
  using (auth.uid() = id);

-- rooms
--
-- Phase 12: previously any signed-in user could read *every* open room
-- via a direct `select * from rooms`, not just one they knew the code
-- for — deliberate at the time (a prospective participant has to be able
-- to read a room by its code before joining), but it meant anyone
-- calling Supabase directly (bypassing this app, publishable key is not
-- a secret) could enumerate every open room's code/name/host, not just
-- look one up. Tightened to host/member-only; discovering a room by code
-- now goes through `find_room_by_code`, a `security definer` function
-- that returns at most one row for an exact code match — lookup, not
-- listing.
create policy "a room is readable by its host or members"
  on public.rooms for select
  to authenticated
  using (
    host_id = auth.uid()
    or public.is_room_member(id, auth.uid())
  );

create policy "a user can create a room they host"
  on public.rooms for insert
  to authenticated
  with check (host_id = auth.uid());

create policy "only the host can update their room"
  on public.rooms for update
  to authenticated
  using (host_id = auth.uid());

-- room_members
create policy "members can read their room's roster"
  on public.room_members for select
  to authenticated
  using (
    user_id = auth.uid()
    or public.is_room_host(room_id, auth.uid())
  );

-- Two separate insert policies (combined with OR): a regular join can only
-- ever self-insert as 'participant'; only the room's actual host can
-- self-insert as 'host', and only for the room they host.
create policy "a user can join an open room as a participant"
  on public.room_members for insert
  to authenticated
  with check (
    user_id = auth.uid()
    and role = 'participant'
    and public.is_room_open(room_id)
  );

create policy "the host can add themselves to their own room"
  on public.room_members for insert
  to authenticated
  with check (
    user_id = auth.uid()
    and role = 'host'
    and public.is_room_host(room_id, auth.uid())
  );

create policy "a member can leave, or the host can remove a member"
  on public.room_members for delete
  to authenticated
  using (
    user_id = auth.uid()
    or public.is_room_host(room_id, auth.uid())
  );

-- community_sessions
create policy "room members can read sessions"
  on public.community_sessions for select
  to authenticated
  using (
    public.is_room_host(room_id, auth.uid())
    or public.is_room_member(room_id, auth.uid())
  );

create policy "only the host can create a session in their room"
  on public.community_sessions for insert
  to authenticated
  with check (public.is_room_host(room_id, auth.uid()));

create policy "only the host can update their room's session"
  on public.community_sessions for update
  to authenticated
  using (public.is_room_host(room_id, auth.uid()));

-- participant_sessions — split by operation (not `for all`) because INSERT
-- needs a stricter check than SELECT/UPDATE/DELETE.
create policy "a participant can read their own session row"
  on public.participant_sessions for select
  to authenticated
  using (user_id = auth.uid());

create policy "the host can read all participant rows in their room"
  on public.participant_sessions for select
  to authenticated
  using (
    exists (
      select 1 from public.community_sessions cs
      where cs.id = participant_sessions.community_session_id
        and public.is_room_host(cs.room_id, auth.uid())
    )
  );

create policy "a user can only create a participant row for a room they belong to"
  on public.participant_sessions for insert
  to authenticated
  with check (
    user_id = auth.uid()
    and exists (
      select 1 from public.community_sessions cs
      where cs.id = community_session_id
        and public.is_room_member(cs.room_id, auth.uid())
    )
  );

create policy "a participant can update only their own session row"
  on public.participant_sessions for update
  to authenticated
  using (user_id = auth.uid());

create policy "a participant can delete only their own session row"
  on public.participant_sessions for delete
  to authenticated
  using (user_id = auth.uid());
