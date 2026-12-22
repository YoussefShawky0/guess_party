-- 006 Friends (specs/006-friends/plan.md).
--
-- Players keep the people they play with: a permanent friend code per account
-- (guests included), friend requests, a friends list, blocks, and invites to a
-- waiting Online room. The game itself does not change: accepting an invite
-- goes through the unchanged public.join_room.
--
-- Rules carried by this migration:
--   * Every write is a SECURITY DEFINER RPC with search_path ''. Clients get
--     SELECT on friend_room_invites only (Realtime, invitee rows only).
--   * Names and avatars are never stored here. private.friend_person derives
--     them live from auth.users.raw_user_meta_data; the email is never used.
--   * Lock order: room (private.lock_room), then both accounts in UUID order
--     (private.lock_friend_accounts), then the invite row. Every relationship
--     write takes the two account locks before it reads blocks, friendships or
--     limits. Nothing takes a room lock while holding account locks, apart from
--     join_room re-entering the room lock respond_friend_room_invite already
--     holds (a re-entrant re-acquire, never a wait).
--   * Account locks use the two-int4 advisory key space. private.lock_room and
--     the chat rate limiter use the one-bigint space; PostgreSQL keeps the two
--     spaces apart, so the keys cannot collide.
--
-- Idempotent: create ... if not exists, create or replace, drop policy if
-- exists, guarded publication change; revoke/grant are absolute.

create extension if not exists pgcrypto with schema extensions;

-- ---------------------------------------------------------------------------
-- 1. Tables
-- ---------------------------------------------------------------------------

create table if not exists public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  friend_code text not null unique
    check (friend_code ~ '^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{8}$'),
  created_at timestamptz not null default now()
);

-- One row per unordered pair: user_low < user_high. A declined or cancelled
-- request is deleted, so only live rows exist (nothing stale to count).
create table if not exists public.friendships (
  user_low uuid not null references auth.users(id) on delete cascade,
  user_high uuid not null references auth.users(id) on delete cascade,
  requested_by uuid not null,
  status text not null default 'pending'
    check (status in ('pending', 'accepted')),
  created_at timestamptz not null default now(),
  responded_at timestamptz,
  primary key (user_low, user_high),
  constraint friendships_ordered_pair check (user_low < user_high),
  constraint friendships_requested_by_member
    check (requested_by = user_low or requested_by = user_high)
);

create index if not exists friendships_user_high_idx
  on public.friendships (user_high);
create index if not exists friendships_pending_requester_idx
  on public.friendships (requested_by)
  where status = 'pending';

create table if not exists public.user_blocks (
  blocker_id uuid not null references auth.users(id) on delete cascade,
  blocked_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  constraint user_blocks_not_self check (blocker_id <> blocked_id)
);

create index if not exists user_blocks_blocked_idx
  on public.user_blocks (blocked_id);

create table if not exists public.friend_room_invites (
  id uuid primary key default gen_random_uuid(),
  room_id uuid not null references public.rooms(id) on delete cascade,
  inviter_id uuid not null references auth.users(id) on delete cascade,
  invitee_id uuid not null references auth.users(id) on delete cascade,
  status text not null default 'pending'
    check (status in ('pending', 'accepted', 'declined', 'cancelled')),
  created_at timestamptz not null default now(),
  responded_at timestamptz,
  constraint friend_room_invites_not_self check (inviter_id <> invitee_id)
);

create index if not exists friend_room_invites_room_invitee_idx
  on public.friend_room_invites (room_id, invitee_id);
create index if not exists friend_room_invites_inviter_idx
  on public.friend_room_invites (inviter_id);
create index if not exists friend_room_invites_invitee_created_idx
  on public.friend_room_invites (invitee_id, created_at desc);
-- At most one live (pending or declined) invite per room and person. An
-- expired pending invite is set to 'cancelled' before its replacement.
create unique index if not exists friend_room_invites_live_uidx
  on public.friend_room_invites (room_id, invitee_id)
  where status in ('pending', 'declined');

-- ---------------------------------------------------------------------------
-- 2. RLS and table privileges
-- ---------------------------------------------------------------------------

alter table public.profiles enable row level security;
alter table public.friendships enable row level security;
alter table public.user_blocks enable row level security;
alter table public.friend_room_invites enable row level security;

-- Supabase default privileges grant ALL on new public tables to the Data API
-- roles; take everything back, then allow the one read Realtime needs.
revoke all on table
  public.profiles,
  public.friendships,
  public.user_blocks,
  public.friend_room_invites
from anon, authenticated;

grant select on table public.friend_room_invites to authenticated;

drop policy if exists "Invitees can view their friend room invites" on public.friend_room_invites;
create policy "Invitees can view their friend room invites"
  on public.friend_room_invites for select to authenticated
  using (invitee_id = (select auth.uid()));

-- Realtime: a signal only; the app refetches get_my_room_invites().
do $$
begin
  if not exists (
    select 1
    from pg_catalog.pg_publication_tables ppt
    where ppt.pubname = 'supabase_realtime'
      and ppt.schemaname = 'public'
      and ppt.tablename = 'friend_room_invites'
  ) then
    alter publication supabase_realtime add table public.friend_room_invites;
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- 3. Private helpers (postgres only)
-- ---------------------------------------------------------------------------

-- Both accounts, UUID order, two-int4 advisory key space (namespace 6006).
create or replace function private.lock_friend_accounts(p_a uuid, p_b uuid)
returns void
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_first uuid := least(p_a, p_b);
  v_second uuid := greatest(p_a, p_b);
begin
  if v_first is null or v_second is null then
    raise exception using errcode = '22004', message = 'USER_ID_REQUIRED';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(6006, pg_catalog.hashtext(v_first::text));

  if v_second <> v_first then
    perform pg_catalog.pg_advisory_xact_lock(6006, pg_catalog.hashtext(v_second::text));
  end if;
end;
$$;

-- The only place a person's name and avatar come from. Pure function of the
-- metadata so list queries join auth.users once instead of once per person.
-- display_name, then username: the first string of 2-20 characters (after
-- trimming spaces) wins; otherwise 'Player'. The result always satisfies the
-- join_room username rule. Non-object metadata and non-string values are
-- ignored. The email is never read.
create or replace function private.friend_person(p_user_id uuid, p_meta jsonb)
returns jsonb
language sql
immutable
set search_path to ''
as $$
  select jsonb_build_object(
    'user_id', p_user_id,
    'display_name', coalesce(
      (
        select c.name
        from (
          select 1 as ord,
                 case when jsonb_typeof(p_meta) = 'object'
                       and jsonb_typeof(p_meta -> 'display_name') = 'string'
                      then btrim(p_meta ->> 'display_name') end as name
          union all
          select 2,
                 case when jsonb_typeof(p_meta) = 'object'
                       and jsonb_typeof(p_meta -> 'username') = 'string'
                      then btrim(p_meta ->> 'username') end
        ) c
        where char_length(c.name) between 2 and 20
        order by c.ord
        limit 1
      ),
      'Player'
    ),
    'avatar_id',
      case when jsonb_typeof(p_meta) = 'object'
            and jsonb_typeof(p_meta -> 'avatar_id') = 'string'
            and (p_meta ->> 'avatar_id') ~ '^a[0-9]{2}$'
           then p_meta ->> 'avatar_id' end
  );
$$;

-- 8 characters from a 32-character alphabet. 32 divides 256, so byte & 31 is
-- exactly uniform. gen_random_bytes is pgcrypto's CSPRNG.
create or replace function private.random_friend_code()
returns text
language sql
volatile
set search_path to ''
as $$
  select string_agg(
    substr('ABCDEFGHJKLMNPQRSTUVWXYZ23456789', (get_byte(b.bytes, g.i) & 31) + 1, 1),
    '' order by g.i
  )
  from (select extensions.gen_random_bytes(8) as bytes) b
  cross join generate_series(0, 7) as g(i);
$$;

-- Returns the account's code, creating it on first need. Safe when two calls
-- create the same profile at once: the loser's insert waits on the unique
-- index, does nothing, and the re-select sees the winner's row. A code
-- collision also does nothing and finds no row, so it retries.
create or replace function private.ensure_friend_code(p_user_id uuid)
returns text
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_code text;
  v_attempt integer;
begin
  select pr.friend_code into v_code
  from public.profiles pr
  where pr.user_id = p_user_id;

  if v_code is not null then
    return v_code;
  end if;

  if not exists (select 1 from auth.users u where u.id = p_user_id) then
    raise exception using errcode = 'P0002', message = 'PLAYER_NOT_FOUND';
  end if;

  for v_attempt in 1..10 loop
    insert into public.profiles (user_id, friend_code)
    values (p_user_id, private.random_friend_code())
    on conflict do nothing
    returning friend_code into v_code;

    if v_code is not null then
      return v_code;
    end if;

    select pr.friend_code into v_code
    from public.profiles pr
    where pr.user_id = p_user_id;

    if v_code is not null then
      return v_code;
    end if;
  end loop;

  raise exception using errcode = 'P0001', message = 'FRIEND_CODE_GENERATION_FAILED';
end;
$$;

-- Shared body of both send RPCs. p_target must be a real account.
--   lock accounts -> my block (UNBLOCK_FIRST) -> existing relation ->
--   my own limits -> their block (silent 'sent', nothing stored) -> insert.
-- My limits come before their block so the answer never depends on it.
create or replace function private.request_friend(p_me uuid, p_target uuid)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_low uuid := least(p_me, p_target);
  v_high uuid := greatest(p_me, p_target);
  v_row public.friendships%rowtype;
begin
  if p_me = p_target then
    raise exception using errcode = '22023', message = 'CANNOT_ADD_SELF';
  end if;

  perform private.ensure_friend_code(p_me);
  perform private.ensure_friend_code(p_target);

  perform private.lock_friend_accounts(p_me, p_target);

  if exists (
    select 1 from public.user_blocks b
    where b.blocker_id = p_me and b.blocked_id = p_target
  ) then
    raise exception using errcode = 'P0001', message = 'UNBLOCK_FIRST';
  end if;

  select f.* into v_row
  from public.friendships f
  where f.user_low = v_low and f.user_high = v_high
  for update;

  if found then
    if v_row.status = 'accepted' then
      return jsonb_build_object('status', 'accepted');
    end if;

    if v_row.requested_by = p_me then
      return jsonb_build_object('status', 'sent');
    end if;

    -- They asked me first: this accepts their request. Both people's friend
    -- counts are checked.
    if (
      select count(*) from public.friendships f
      where (f.user_low = p_me or f.user_high = p_me) and f.status = 'accepted'
    ) >= 200 or (
      select count(*) from public.friendships f
      where (f.user_low = p_target or f.user_high = p_target) and f.status = 'accepted'
    ) >= 200 then
      raise exception using errcode = 'P0001', message = 'FRIEND_LIMIT_REACHED';
    end if;

    update public.friendships f
    set status = 'accepted', responded_at = now()
    where f.user_low = v_low and f.user_high = v_high;

    return jsonb_build_object('status', 'accepted');
  end if;

  if (
    select count(*) from public.friendships f
    where (f.user_low = p_me or f.user_high = p_me) and f.status = 'accepted'
  ) >= 200 or (
    select count(*) from public.friendships f
    where f.requested_by = p_me and f.status = 'pending'
  ) >= 50 then
    raise exception using errcode = 'P0001', message = 'FRIEND_LIMIT_REACHED';
  end if;

  if exists (
    select 1 from public.user_blocks b
    where b.blocker_id = p_target and b.blocked_id = p_me
  ) then
    return jsonb_build_object('status', 'sent');
  end if;

  insert into public.friendships (user_low, user_high, requested_by, status)
  values (v_low, v_high, p_me, 'pending');

  return jsonb_build_object('status', 'sent');
end;
$$;

-- ---------------------------------------------------------------------------
-- 4. Client RPCs
-- ---------------------------------------------------------------------------

create or replace function public.get_friends_overview()
returns jsonb
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_me uuid := (select auth.uid());
  v_code text;
  v_meta jsonb;
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  v_code := private.ensure_friend_code(v_me);

  select u.raw_user_meta_data into v_meta
  from auth.users u
  where u.id = v_me;

  return jsonb_build_object(
    'me', private.friend_person(v_me, v_meta)
            || jsonb_build_object('friend_code', v_code),
    'friends', (
      select coalesce(jsonb_agg(x.person order by lower(x.person ->> 'display_name'), x.uid), '[]'::jsonb)
      from (
        select o.uid, private.friend_person(u.id, u.raw_user_meta_data) as person
        from (
          select case when f.user_low = v_me then f.user_high else f.user_low end as uid
          from public.friendships f
          where (f.user_low = v_me or f.user_high = v_me)
            and f.status = 'accepted'
        ) o
        join auth.users u on u.id = o.uid
      ) x
    ),
    'incoming', (
      select coalesce(jsonb_agg(x.person order by x.created_at desc, x.uid), '[]'::jsonb)
      from (
        select o.uid, o.created_at, private.friend_person(u.id, u.raw_user_meta_data) as person
        from (
          select f.requested_by as uid, f.created_at
          from public.friendships f
          where (f.user_low = v_me or f.user_high = v_me)
            and f.status = 'pending'
            and f.requested_by <> v_me
        ) o
        join auth.users u on u.id = o.uid
      ) x
    ),
    'outgoing', (
      select coalesce(jsonb_agg(x.person order by x.created_at desc, x.uid), '[]'::jsonb)
      from (
        select o.uid, o.created_at, private.friend_person(u.id, u.raw_user_meta_data) as person
        from (
          select case when f.user_low = v_me then f.user_high else f.user_low end as uid,
                 f.created_at
          from public.friendships f
          where f.requested_by = v_me
            and f.status = 'pending'
        ) o
        join auth.users u on u.id = o.uid
      ) x
    ),
    'blocked', (
      select coalesce(jsonb_agg(x.person order by x.created_at desc, x.uid), '[]'::jsonb)
      from (
        select b.blocked_id as uid, b.created_at,
               private.friend_person(u.id, u.raw_user_meta_data) as person
        from public.user_blocks b
        join auth.users u on u.id = b.blocked_id
        where b.blocker_id = v_me
      ) x
    )
  );
end;
$$;

create or replace function public.send_friend_request_by_code(p_code text)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_me uuid := (select auth.uid());
  v_code text := upper(regexp_replace(coalesce(p_code, ''), '[[:space:]-]', '', 'g'));
  v_target uuid;
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  if v_code !~ '^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{8}$' then
    raise exception using errcode = 'P0002', message = 'FRIEND_CODE_NOT_FOUND';
  end if;

  select pr.user_id into v_target
  from public.profiles pr
  where pr.friend_code = v_code;

  if v_target is null then
    raise exception using errcode = 'P0002', message = 'FRIEND_CODE_NOT_FOUND';
  end if;

  return private.request_friend(v_me, v_target);
end;
$$;

create or replace function public.send_friend_request_to_player(p_player_id uuid)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_me uuid := (select auth.uid());
  v_target uuid;
  v_room_id uuid;
  v_game_mode text;
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  select p.user_id, p.room_id, r.game_mode
    into v_target, v_room_id, v_game_mode
  from public.players p
  join public.rooms r on r.id = p.room_id
  where p.id = p_player_id;

  -- Unknown player and "not in that room" are the same answer, so a
  -- non-member learns nothing about player ids. Presence does not matter.
  if v_room_id is null or not exists (
    select 1 from public.players m
    where m.room_id = v_room_id and m.user_id = v_me
  ) then
    raise exception using errcode = '42501', message = 'ROOM_MEMBER_REQUIRED';
  end if;

  if v_game_mode is distinct from 'online' then
    raise exception using errcode = '42501', message = 'ONLINE_ROOM_REQUIRED';
  end if;

  if v_target = v_me then
    raise exception using errcode = '22023', message = 'CANNOT_ADD_SELF';
  end if;

  -- ensure_friend_code raises PLAYER_NOT_FOUND for a missing account and
  -- creates the target's code if their app never did.
  return private.request_friend(v_me, v_target);
end;
$$;

create or replace function public.respond_friend_request(p_user_id uuid, p_accept boolean)
returns void
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_me uuid := (select auth.uid());
  v_low uuid := least(v_me, p_user_id);
  v_high uuid := greatest(v_me, p_user_id);
  v_row public.friendships%rowtype;
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  if p_user_id is null or p_user_id = v_me then
    raise exception using errcode = 'P0002', message = 'FRIEND_REQUEST_NOT_FOUND';
  end if;

  perform private.lock_friend_accounts(v_me, p_user_id);

  select f.* into v_row
  from public.friendships f
  where f.user_low = v_low and f.user_high = v_high
  for update;

  -- Accepting a request that is already accepted is a no-op.
  if found and v_row.status = 'accepted' and coalesce(p_accept, false) then
    return;
  end if;

  if not found or v_row.status <> 'pending' or v_row.requested_by <> p_user_id then
    raise exception using errcode = 'P0002', message = 'FRIEND_REQUEST_NOT_FOUND';
  end if;

  if not coalesce(p_accept, false) then
    delete from public.friendships f
    where f.user_low = v_low and f.user_high = v_high;
    return;
  end if;

  if (
    select count(*) from public.friendships f
    where (f.user_low = v_me or f.user_high = v_me) and f.status = 'accepted'
  ) >= 200 or (
    select count(*) from public.friendships f
    where (f.user_low = p_user_id or f.user_high = p_user_id) and f.status = 'accepted'
  ) >= 200 then
    raise exception using errcode = 'P0001', message = 'FRIEND_LIMIT_REACHED';
  end if;

  update public.friendships f
  set status = 'accepted', responded_at = now()
  where f.user_low = v_low and f.user_high = v_high;
end;
$$;

-- Ends a friendship or cancels my own sent request; an incoming request is
-- left for respond_friend_request. Pending room invites between the two are
-- cancelled too (they could no longer be accepted). No-op if nothing exists.
create or replace function public.remove_friend(p_user_id uuid)
returns void
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_me uuid := (select auth.uid());
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  if p_user_id is null or p_user_id = v_me then
    return;
  end if;

  perform private.lock_friend_accounts(v_me, p_user_id);

  delete from public.friendships f
  where f.user_low = least(v_me, p_user_id)
    and f.user_high = greatest(v_me, p_user_id)
    and (f.status = 'accepted' or f.requested_by = v_me);

  update public.friend_room_invites i
  set status = 'cancelled', responded_at = now()
  where i.status = 'pending'
    and ((i.inviter_id = v_me and i.invitee_id = p_user_id)
      or (i.inviter_id = p_user_id and i.invitee_id = v_me));
end;
$$;

create or replace function public.block_user(p_user_id uuid)
returns void
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_me uuid := (select auth.uid());
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  if p_user_id = v_me then
    raise exception using errcode = '22023', message = 'CANNOT_ADD_SELF';
  end if;

  if p_user_id is null or not exists (select 1 from auth.users u where u.id = p_user_id) then
    raise exception using errcode = 'P0002', message = 'PLAYER_NOT_FOUND';
  end if;

  perform private.lock_friend_accounts(v_me, p_user_id);

  insert into public.user_blocks (blocker_id, blocked_id)
  values (v_me, p_user_id)
  on conflict (blocker_id, blocked_id) do nothing;

  delete from public.friendships f
  where f.user_low = least(v_me, p_user_id)
    and f.user_high = greatest(v_me, p_user_id);

  update public.friend_room_invites i
  set status = 'cancelled', responded_at = now()
  where i.status = 'pending'
    and ((i.inviter_id = v_me and i.invitee_id = p_user_id)
      or (i.inviter_id = p_user_id and i.invitee_id = v_me));
end;
$$;

create or replace function public.unblock_user(p_user_id uuid)
returns void
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_me uuid := (select auth.uid());
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  if p_user_id is null or p_user_id = v_me then
    return;
  end if;

  perform private.lock_friend_accounts(v_me, p_user_id);

  delete from public.user_blocks b
  where b.blocker_id = v_me and b.blocked_id = p_user_id;
end;
$$;

-- relation: none | outgoing | incoming | friends | blocked (a block I made).
-- If they blocked me it reads 'none'. Members only; Online rooms only.
create or replace function public.get_room_friend_relations(p_room_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path to ''
as $$
declare
  v_me uuid := (select auth.uid());
  v_game_mode text;
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  select r.game_mode into v_game_mode
  from public.rooms r
  where r.id = p_room_id;

  if v_game_mode is null or not exists (
    select 1 from public.players m
    where m.room_id = p_room_id and m.user_id = v_me
  ) then
    raise exception using errcode = '42501', message = 'ROOM_MEMBER_REQUIRED';
  end if;

  if v_game_mode <> 'online' then
    raise exception using errcode = '42501', message = 'ONLINE_ROOM_REQUIRED';
  end if;

  return (
    select coalesce(jsonb_agg(
      jsonb_build_object(
        'player_id', p.id,
        'relation', case
          when b.blocker_id is not null then 'blocked'
          when f.status = 'accepted' then 'friends'
          when f.status = 'pending' and f.requested_by = v_me then 'outgoing'
          when f.status = 'pending' then 'incoming'
          else 'none'
        end
      )
      order by p.created_at, p.id
    ), '[]'::jsonb)
    from public.players p
    left join public.user_blocks b
      on b.blocker_id = v_me and b.blocked_id = p.user_id
    left join public.friendships f
      on f.user_low = least(v_me, p.user_id)
     and f.user_high = greatest(v_me, p.user_id)
    where p.room_id = p_room_id
      and p.user_id <> v_me
  );
end;
$$;

create or replace function public.invite_friend_to_room(p_room_id uuid, p_friend_id uuid)
returns void
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_me uuid := (select auth.uid());
  v_room public.rooms%rowtype;
  v_live public.friend_room_invites%rowtype;
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  if p_room_id is null then
    raise exception using errcode = 'P0002', message = 'ROOM_NOT_FOUND';
  end if;

  -- 1. room
  perform private.lock_room(p_room_id);

  select r.* into v_room
  from public.rooms r
  where r.id = p_room_id;

  if not found then
    raise exception using errcode = 'P0002', message = 'ROOM_NOT_FOUND';
  end if;

  if not exists (
    select 1 from public.players m
    where m.room_id = v_room.id and m.user_id = v_me and m.is_online is true
  ) then
    raise exception using errcode = '42501', message = 'ROOM_MEMBER_REQUIRED';
  end if;

  if v_room.game_mode <> 'online' then
    raise exception using errcode = '42501', message = 'ONLINE_ROOM_REQUIRED';
  end if;

  if v_room.status <> 'waiting' then
    raise exception using errcode = 'P0001', message = 'ROOM_ALREADY_STARTED';
  end if;

  if p_friend_id is null or p_friend_id = v_me then
    raise exception using errcode = '42501', message = 'NOT_FRIENDS';
  end if;

  -- 2. accounts
  perform private.lock_friend_accounts(v_me, p_friend_id);

  if not exists (
    select 1 from public.friendships f
    where f.user_low = least(v_me, p_friend_id)
      and f.user_high = greatest(v_me, p_friend_id)
      and f.status = 'accepted'
  ) or exists (
    select 1 from public.user_blocks b
    where (b.blocker_id = v_me and b.blocked_id = p_friend_id)
       or (b.blocker_id = p_friend_id and b.blocked_id = v_me)
  ) then
    raise exception using errcode = '42501', message = 'NOT_FRIENDS';
  end if;

  -- Already online in the room: nothing to invite.
  if exists (
    select 1 from public.players p
    where p.room_id = v_room.id and p.user_id = p_friend_id and p.is_online is true
  ) then
    return;
  end if;

  -- 3. invite row
  select i.* into v_live
  from public.friend_room_invites i
  where i.room_id = v_room.id
    and i.invitee_id = p_friend_id
    and i.status in ('pending', 'declined')
  for update;

  if found then
    if v_live.status = 'declined'
       or v_live.created_at > now() - interval '30 minutes' then
      return;
    end if;

    -- Expired pending invite: retire it, then issue a fresh one.
    update public.friend_room_invites i
    set status = 'cancelled', responded_at = now()
    where i.id = v_live.id;
  end if;

  insert into public.friend_room_invites (room_id, inviter_id, invitee_id)
  values (v_room.id, v_me, p_friend_id);
end;
$$;

create or replace function public.get_my_room_invites()
returns jsonb
language plpgsql
stable
security definer
set search_path to ''
as $$
declare
  v_me uuid := (select auth.uid());
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  return (
    select coalesce(jsonb_agg(
      jsonb_build_object(
        'id', i.id,
        'room_id', i.room_id,
        'expires_in_seconds', greatest(
          0,
          ceil(extract(epoch from (i.created_at + interval '30 minutes' - now())))
        )::integer,
        'inviter', private.friend_person(u.id, u.raw_user_meta_data)
      )
      order by i.created_at desc, i.id
    ), '[]'::jsonb)
    from public.friend_room_invites i
    join public.rooms r on r.id = i.room_id
    join auth.users u on u.id = i.inviter_id
    where i.invitee_id = v_me
      and i.status = 'pending'
      and i.created_at > now() - interval '30 minutes'
      and r.status = 'waiting'
      and r.game_mode = 'online'
      and exists (
        select 1 from public.friendships f
        where f.user_low = least(v_me, i.inviter_id)
          and f.user_high = greatest(v_me, i.inviter_id)
          and f.status = 'accepted'
      )
      and not exists (
        select 1 from public.user_blocks b
        where (b.blocker_id = v_me and b.blocked_id = i.inviter_id)
           or (b.blocker_id = i.inviter_id and b.blocked_id = v_me)
      )
      and not exists (
        select 1 from public.players p
        where p.room_id = i.room_id and p.user_id = v_me and p.is_online is true
      )
  );
end;
$$;

-- Accept: room lock -> account locks -> invite FOR UPDATE -> re-check ->
-- pick the name -> public.join_room exactly once -> mark accepted. If
-- join_room raises (ROOM_FULL, ...), the whole call rolls back and the
-- invite stays as it was. Decline works even when the invite has expired.
create or replace function public.respond_friend_room_invite(p_invite_id uuid, p_accept boolean)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_me uuid := (select auth.uid());
  v_peek public.friend_room_invites%rowtype;
  v_invite public.friend_room_invites%rowtype;
  v_room public.rooms%rowtype;
  v_existing public.players%rowtype;
  v_person jsonb;
  v_base text;
  v_name text;
  v_avatar_id text;
  v_result jsonb;
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  -- Unlocked read, only to learn the room.
  select i.* into v_peek
  from public.friend_room_invites i
  where i.id = p_invite_id
    and i.invitee_id = v_me;

  if not found then
    raise exception using errcode = 'P0002', message = 'INVITE_NOT_FOUND';
  end if;

  if not coalesce(p_accept, false) then
    -- Only the invite row is written, so no room or account lock is needed
    -- (the invite row is last in the lock order). Expired invites decline
    -- fine; answered or cancelled ones are left alone.
    update public.friend_room_invites i
    set status = 'declined', responded_at = now()
    where i.id = p_invite_id
      and i.invitee_id = v_me
      and i.status = 'pending';
    return null;
  end if;

  -- 1. room
  perform private.lock_room(v_peek.room_id);

  select r.* into v_room
  from public.rooms r
  where r.id = v_peek.room_id;

  if not found then
    raise exception using errcode = 'P0002', message = 'INVITE_NOT_FOUND';
  end if;

  -- 2. accounts
  perform private.lock_friend_accounts(v_me, v_peek.inviter_id);

  -- 3. invite row, then check everything again
  select i.* into v_invite
  from public.friend_room_invites i
  where i.id = p_invite_id
    and i.invitee_id = v_me
  for update;

  if not found then
    raise exception using errcode = 'P0002', message = 'INVITE_NOT_FOUND';
  end if;

  select p.* into v_existing
  from public.players p
  where p.room_id = v_room.id
    and p.user_id = v_me;

  -- Accepting twice: same result while I am still in the waiting room.
  if v_invite.status = 'accepted' then
    if v_room.status = 'waiting' and v_existing.id is not null then
      return jsonb_build_object('room_id', v_room.id, 'username', v_existing.username);
    end if;
    if v_room.status <> 'waiting' then
      raise exception using errcode = 'P0001', message = 'INVITE_EXPIRED';
    end if;
    raise exception using errcode = 'P0002', message = 'INVITE_NOT_FOUND';
  end if;

  if v_invite.status <> 'pending' then
    raise exception using errcode = 'P0002', message = 'INVITE_NOT_FOUND';
  end if;

  if v_invite.created_at <= now() - interval '30 minutes'
     or v_room.status is distinct from 'waiting'
     or v_room.game_mode is distinct from 'online' then
    raise exception using errcode = 'P0001', message = 'INVITE_EXPIRED';
  end if;

  if not exists (
    select 1 from public.friendships f
    where f.user_low = least(v_me, v_invite.inviter_id)
      and f.user_high = greatest(v_me, v_invite.inviter_id)
      and f.status = 'accepted'
  ) or exists (
    select 1 from public.user_blocks b
    where (b.blocker_id = v_me and b.blocked_id = v_invite.inviter_id)
       or (b.blocker_id = v_invite.inviter_id and b.blocked_id = v_me)
  ) then
    raise exception using errcode = '42501', message = 'NOT_FRIENDS';
  end if;

  if v_existing.id is not null then
    -- Keep my name, seat and seat avatar in this room.
    v_name := v_existing.username;
    v_avatar_id := v_existing.avatar_id;
  else
    select private.friend_person(u.id, u.raw_user_meta_data) into v_person
    from auth.users u
    where u.id = v_me;

    v_base := coalesce(v_person ->> 'display_name', 'Player');
    v_avatar_id := v_person ->> 'avatar_id';

    -- First free name, case-insensitive against every player row of the
    -- room (online or not, as join_room checks). n = 1 is the bare name;
    -- n >= 2 appends ' n', truncating the base so the result fits 20.
    -- The room has fewer rows than candidates, so one is always free.
    select c.name into v_name
    from (
      select g.n,
             case when g.n = 1 then v_base
                  else rtrim(left(v_base, 20 - char_length(' ' || g.n::text))) || ' ' || g.n::text
             end as name
      from generate_series(
        1,
        (select count(*)::integer + 1 from public.players p where p.room_id = v_room.id)
      ) as g(n)
    ) c
    where not exists (
      select 1 from public.players p
      where p.room_id = v_room.id
        and lower(p.username) = lower(c.name)
    )
    order by c.n
    limit 1;
  end if;

  -- Capacity, status and username rules stay in join_room. It re-enters the
  -- room lock this call already holds.
  v_result := public.join_room(v_room.room_code, v_name, v_avatar_id);

  update public.friend_room_invites i
  set status = 'accepted', responded_at = now()
  where i.id = v_invite.id;

  return jsonb_build_object(
    'room_id', v_room.id,
    'username', v_result -> 'player' ->> 'username'
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- 5. Routine ACLs
-- ---------------------------------------------------------------------------
-- Supabase default privileges grant EXECUTE on new functions directly to the
-- Data API roles, so revoke from all of them, then grant exactly.

revoke all on function private.lock_friend_accounts(uuid, uuid) from public, anon, authenticated, service_role;
revoke all on function private.friend_person(uuid, jsonb) from public, anon, authenticated, service_role;
revoke all on function private.random_friend_code() from public, anon, authenticated, service_role;
revoke all on function private.ensure_friend_code(uuid) from public, anon, authenticated, service_role;
revoke all on function private.request_friend(uuid, uuid) from public, anon, authenticated, service_role;
grant execute on function private.lock_friend_accounts(uuid, uuid) to postgres;
grant execute on function private.friend_person(uuid, jsonb) to postgres;
grant execute on function private.random_friend_code() to postgres;
grant execute on function private.ensure_friend_code(uuid) to postgres;
grant execute on function private.request_friend(uuid, uuid) to postgres;

revoke all on function public.get_friends_overview() from public, anon, authenticated, service_role;
revoke all on function public.send_friend_request_by_code(text) from public, anon, authenticated, service_role;
revoke all on function public.send_friend_request_to_player(uuid) from public, anon, authenticated, service_role;
revoke all on function public.respond_friend_request(uuid, boolean) from public, anon, authenticated, service_role;
revoke all on function public.remove_friend(uuid) from public, anon, authenticated, service_role;
revoke all on function public.block_user(uuid) from public, anon, authenticated, service_role;
revoke all on function public.unblock_user(uuid) from public, anon, authenticated, service_role;
revoke all on function public.get_room_friend_relations(uuid) from public, anon, authenticated, service_role;
revoke all on function public.invite_friend_to_room(uuid, uuid) from public, anon, authenticated, service_role;
revoke all on function public.get_my_room_invites() from public, anon, authenticated, service_role;
revoke all on function public.respond_friend_room_invite(uuid, boolean) from public, anon, authenticated, service_role;

grant execute on function public.get_friends_overview() to authenticated, postgres, service_role;
grant execute on function public.send_friend_request_by_code(text) to authenticated, postgres, service_role;
grant execute on function public.send_friend_request_to_player(uuid) to authenticated, postgres, service_role;
grant execute on function public.respond_friend_request(uuid, boolean) to authenticated, postgres, service_role;
grant execute on function public.remove_friend(uuid) to authenticated, postgres, service_role;
grant execute on function public.block_user(uuid) to authenticated, postgres, service_role;
grant execute on function public.unblock_user(uuid) to authenticated, postgres, service_role;
grant execute on function public.get_room_friend_relations(uuid) to authenticated, postgres, service_role;
grant execute on function public.invite_friend_to_room(uuid, uuid) to authenticated, postgres, service_role;
grant execute on function public.get_my_room_invites() to authenticated, postgres, service_role;
grant execute on function public.respond_friend_room_invite(uuid, boolean) to authenticated, postgres, service_role;
