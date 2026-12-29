-- 017 Pre-launch limits.
--
--  1. Hints and votes. A client UPDATE (or the update half of an upsert) that
--     changes nothing is skipped: no row version, no round_revisions bump, the
--     statement still succeeds. A client may change only hints.content and
--     votes.voted_player_id; any other column change is refused (42501
--     COLUMN_UPDATE_FORBIDDEN). Each real client write (the first insert
--     included) is counted per round, player and kind in
--     private.round_change_counts; the 21st raises PT429 TOO_MANY_CHANGES
--     (HTTP 429) before the revision is bumped. postgres and service_role
--     writes are never counted or refused here. Scoring and phase rules are
--     unchanged.
--  2. Coming back online. Every false -> true flip of the caller's own seat
--     (a REST update or a rejoin through join_room / an invite) takes a slot:
--     60 per account in a fixed 10-minute window, then PT429
--     TOO_MANY_CHANGES. Going offline is never limited. Heartbeats (true ->
--     true) never reach the trigger (WHEN clause), so they stay as cheap as
--     before and are still absorbed by trigger_absorb_client_heartbeat.
--  3. New rooms. create_room (and create_rematch, which calls it) takes a
--     slot after the replay check: 30 new rooms per account in a fixed
--     60-minute window, both modes together, then PT429 TOO_MANY_ROOMS. A
--     replay of a request id returns the same room and takes no slot; a
--     failed creation rolls its slot back with everything else.
--     Windows for 2 and 3 live in private.action_windows (one row per account
--     and action, RLS on, no client grants, cascades from auth.users).
--  4. mark_stale_players_offline: a waiting room never treats less than 300 s
--     as stale (the host leaves the app to share the code). Active rooms keep
--     the 60 s floor. Both overloads.
--  5. get_round_for_player_v2 shows the word to every Online participant when
--     the round's imposter is gone (imposter_player_id set null by account
--     deletion). A live imposter still gets null until results.
--  6. respond_rematch_invite: an accepted invite whose caller still sits
--     online in the started room answers with the same {room, player} session
--     again instead of ROOM_ALREADY_STARTED. Suspension is checked as before;
--     nobody without an online seat gets anything new.
--  7. private.friend_person skips display names that fail
--     private.is_safe_display_name, then falls back to 'Player'.
--  8. private.settle_season pays at most 20 games per account and Cairo day;
--     later ones are settled with 0 coins. Weekend road credit is unchanged.
--  9. A new Online host. When the host is gone from an active room whose
--     latest round is not in results, reconcile prefers the online seats
--     that take part in that round (oldest first), so a seat that came back
--     mid-round (not a participant) is not chosen while a participant is
--     online. With no participant online it chooses as before. Waiting rooms,
--     rounds in results and a current online host are unchanged. reconcile is
--     the only place that elects a host; leaving, stale cleanup, account
--     deletion and room expiry all reach it through the presence trigger.
--
-- Lock order (unchanged; the two new rows are always taken last):
--   code_attempts row -> room advisory lock (several rooms: id order) -> rooms
--   -> rounds -> players -> round_change_counts / round_revisions / presence /
--   invite rows -> action_windows row.
--   * A reconnect takes its action_windows row in a players row trigger, after
--     the statement trigger's room locks, the players row and the capacity
--     trigger's rooms row. create_room takes it after private.lock_room.
--     The app updates one seat per statement. A hand-made statement over many
--     seats of one account may take the row between two seats; two of them at
--     once can only block each other, on that account's own seats.
--   * delete_current_account is unchanged and takes no action_windows row
--     until its final auth.users delete cascades to it, so it stays last there
--     too. Unlike code_attempts, deletion must NOT take this row first: a
--     reconnect waiting for it while holding a room lock would then deadlock.
--   * A hint or vote holds its round FOR SHARE (guard trigger) before its
--     round_change_counts row; finalize_voting, advance_to_voting and account
--     deletion take the round FOR UPDATE first and only reach counter rows by
--     cascade, so they queue on the round.
--
-- Idempotent.

-- ---------------------------------------------------------------------------
-- 0. Account action windows (2 and 3)
-- ---------------------------------------------------------------------------

create table if not exists private.action_windows (
  user_id uuid not null references auth.users(id) on delete cascade,
  action text not null check (action in ('reconnect', 'create_room')),
  window_started_at timestamptz not null default now(),
  uses integer not null default 0 check (uses >= 0),
  primary key (user_id, action)
);

alter table private.action_windows enable row level security;
revoke all privileges on table private.action_windows from public, anon, authenticated, service_role;

-- Takes one slot of a fixed window, starting a new window when the old one is
-- over. Over the limit it raises, which rolls the slot back, so refusals and
-- failed actions never count. An account without an auth row (deleted while
-- its token is still valid) has nothing to count against and is let through.
create or replace function private.take_action_slot(p_user_id uuid, p_action text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_limit integer;
  v_window interval;
  v_uses integer;
begin
  if p_user_id is null then
    return;
  end if;

  case p_action
    when 'reconnect' then
      v_limit := 60;
      v_window := interval '10 minutes';
    when 'create_room' then
      v_limit := 30;
      v_window := interval '60 minutes';
    else
      raise exception using errcode = '22023', message = 'INVALID_ACTION';
  end case;

  begin
    insert into private.action_windows as w (user_id, action, window_started_at, uses)
    values (p_user_id, p_action, now(), 1)
    on conflict (user_id, action) do update
      set uses = case
            when w.window_started_at <= now() - v_window then 1
            else w.uses + 1
          end,
          window_started_at = case
            when w.window_started_at <= now() - v_window then now()
            else w.window_started_at
          end
    returning w.uses into v_uses;
  exception when foreign_key_violation then
    return;
  end;

  if v_uses > v_limit then
    raise exception using
      errcode = 'PT429',
      message = case p_action when 'create_room' then 'TOO_MANY_ROOMS' else 'TOO_MANY_CHANGES' end;
  end if;
end;
$$;

revoke all on function private.take_action_slot(uuid, text) from public, anon, authenticated, service_role;
grant execute on function private.take_action_slot(uuid, text) to postgres;

-- ---------------------------------------------------------------------------
-- 1. Hints and votes
-- ---------------------------------------------------------------------------

create table if not exists private.round_change_counts (
  round_id uuid not null references public.rounds(id) on delete cascade,
  player_id uuid not null references public.players(id) on delete cascade,
  kind text not null check (kind in ('hint', 'vote')),
  changes integer not null default 0 check (changes >= 0),
  primary key (round_id, player_id, kind)
);

-- The primary key covers round_id; deleting a player needs its own index.
create index if not exists idx_round_change_counts_player
on private.round_change_counts using btree (player_id);

alter table private.round_change_counts enable row level security;
revoke all privileges on table private.round_change_counts from public, anon, authenticated, service_role;

-- BEFORE UPDATE, SECURITY INVOKER (current_user tells PostgREST clients from
-- trusted writers, as private.stamp_client_presence does). TG_ARGV[0] is the
-- one column a client may change. Its name sorts after the phase guard, so the
-- phase rules still answer first. Returning NULL skips the row: the upsert
-- succeeds with no new row version and no AFTER trigger (no revision bump).
create or replace function private.skip_unchanged_round_write()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if current_user not in ('anon', 'authenticated') then
    return new;
  end if;

  if to_jsonb(new) = to_jsonb(old) then
    return null;
  end if;

  if (to_jsonb(new) - tg_argv[0]) is distinct from (to_jsonb(old) - tg_argv[0]) then
    raise exception using errcode = '42501', message = 'COLUMN_UPDATE_FORBIDDEN';
  end if;

  return new;
end;
$$;

-- Counts one real client write and refuses the 21st per round, player and
-- kind. Definer because clients have no access to the counter table. The
-- caller must share a room with the counted player (the write itself already
-- passed RLS; this only matters for a direct call).
create or replace function private.count_round_change(
  p_kind text,
  p_round_id uuid,
  p_player_id uuid
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_changes integer;
begin
  if not exists (
    select 1
    from public.players target
    join public.players caller on caller.room_id = target.room_id
    where target.id = p_player_id
      and caller.user_id = (select auth.uid())
  ) then
    return;
  end if;

  insert into private.round_change_counts as c (round_id, player_id, kind, changes)
  values (p_round_id, p_player_id, p_kind, 1)
  on conflict (round_id, player_id, kind) do update
    set changes = c.changes + 1
  returning c.changes into v_changes;

  if v_changes > 20 then
    raise exception using errcode = 'PT429', message = 'TOO_MANY_CHANGES';
  end if;
end;
$$;

-- AFTER INSERT OR UPDATE, SECURITY INVOKER. Fires only for rows really written
-- (an upsert that became a skipped update fires nothing). TG_ARGV: kind, then
-- the player column. Its name sorts before trigger_bump_revision_*, so a
-- refused write raises before the revision is bumped.
create or replace function private.count_client_round_change()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    perform private.count_round_change(
      tg_argv[0],
      new.round_id,
      (to_jsonb(new) ->> tg_argv[1])::uuid
    );
  end if;

  return null;
end;
$$;

revoke all on function private.skip_unchanged_round_write() from public, anon, authenticated, service_role;
revoke all on function private.count_round_change(text, uuid, uuid) from public, anon, authenticated, service_role;
revoke all on function private.count_client_round_change() from public, anon, authenticated, service_role;
grant execute on function private.skip_unchanged_round_write() to postgres;
-- The invoker trigger calls it as the writing role.
grant execute on function private.count_round_change(text, uuid, uuid) to authenticated, postgres;
grant execute on function private.count_client_round_change() to postgres;

drop trigger if exists trigger_skip_unchanged_hint on public.hints;
create trigger trigger_skip_unchanged_hint
before update on public.hints
for each row
execute function private.skip_unchanged_round_write('content');

drop trigger if exists trigger_skip_unchanged_vote on public.votes;
create trigger trigger_skip_unchanged_vote
before update on public.votes
for each row
execute function private.skip_unchanged_round_write('voted_player_id');

drop trigger if exists count_client_hint_changes on public.hints;
create trigger count_client_hint_changes
after insert or update on public.hints
for each row
execute function private.count_client_round_change('hint', 'player_id');

drop trigger if exists count_client_vote_changes on public.votes;
create trigger count_client_vote_changes
after insert or update on public.votes
for each row
execute function private.count_client_round_change('vote', 'voter_player_id');

-- ---------------------------------------------------------------------------
-- 2. Coming back online
-- ---------------------------------------------------------------------------

-- BEFORE UPDATE OF is_online, only for a false/null -> true flip (heartbeats
-- never fire it). Counts when the caller brings their own seat back, through
-- REST or a definer RPC (join_room, invites); stale cleanup, expiry and
-- deletion only go offline. Definer, so it needs no client grant. Its name
-- sorts after trigger_absorb_client_heartbeat and trigger_enforce_room_capacity
-- (room row first) and before trigger_stamp_client_presence.
create or replace function private.limit_client_reconnect()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.user_id = (select auth.uid()) then
    perform private.take_action_slot(new.user_id, 'reconnect');
  end if;

  return new;
end;
$$;

revoke all on function private.limit_client_reconnect() from public, anon, authenticated, service_role;
grant execute on function private.limit_client_reconnect() to postgres;

drop trigger if exists trigger_limit_reconnects on public.players;
create trigger trigger_limit_reconnects
before update of is_online on public.players
for each row
when (old.is_online is not true and new.is_online is true)
execute function private.limit_client_reconnect();

-- ---------------------------------------------------------------------------
-- 3. New rooms
-- ---------------------------------------------------------------------------

-- Latest definition is 20261213000000_local_player_order.sql. Only the slot
-- after the replay check is new. Same signature, so security definer settings
-- and grants are kept; create_rematch calls this function and is covered.
create or replace function public.create_room(
  p_request_id uuid,
  p_category text,
  p_max_rounds integer,
  p_max_players integer,
  p_round_duration integer,
  p_game_mode text,
  p_host_username text,
  p_local_names text[] default array[]::text[],
  p_avatar_id text default null,
  p_local_avatar_ids text[] default null
) returns jsonb
    language plpgsql security definer
    set search_path to ''
    as $$
declare
  v_user_id uuid := (select auth.uid());
  v_room public.rooms%rowtype;
  v_host_username text := btrim(p_host_username);
  v_local_names text[] := coalesce(p_local_names, array[]::text[]);
  v_local_avatar_ids text[] := coalesce(p_local_avatar_ids, array[]::text[]);
  v_host_avatar_id text :=
    case when p_avatar_id ~ '^a[0-9]{2}$' then p_avatar_id else null end;
  v_total_names integer;
  v_room_code text;
  v_attempt integer;
  v_players jsonb;
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  if p_request_id is null then
    raise exception using errcode = '22004', message = 'REQUEST_ID_REQUIRED';
  end if;

  if p_game_mode not in ('online', 'local') then
    raise exception using errcode = '22023', message = 'INVALID_GAME_MODE';
  end if;

  if p_max_rounds < 1 or p_max_rounds > 10
     or p_max_players < 4 or p_max_players > 10
     or p_round_duration < 30 or p_round_duration > 900 then
    raise exception using errcode = '22023', message = 'INVALID_ROOM_SETTINGS';
  end if;

  if char_length(v_host_username) < 2 or char_length(v_host_username) > 20 then
    raise exception using errcode = '22023', message = 'INVALID_USERNAME';
  end if;

  if not exists (
    select 1
    from public.categories c
    where c.key = p_category
      and c.is_active is true
  ) then
    raise exception using errcode = '22023', message = 'INVALID_CATEGORY';
  end if;

  if p_game_mode = 'online' and cardinality(v_local_names) <> 0 then
    raise exception using errcode = '22023', message = 'LOCAL_NAMES_NOT_ALLOWED';
  end if;

  v_total_names := 1 + cardinality(v_local_names);

  if p_game_mode = 'local' then
    if v_total_names < 4 or v_total_names > p_max_players then
      raise exception using errcode = '22023', message = 'INVALID_LOCAL_PLAYER_COUNT';
    end if;

    if exists (
      select 1
      from unnest(v_local_names) n(name)
      where char_length(btrim(n.name)) < 2
         or char_length(btrim(n.name)) > 20
    ) then
      raise exception using errcode = '22023', message = 'INVALID_USERNAME';
    end if;

    if (
      select count(*) <> count(distinct lower(btrim(n.name)))
      from unnest(array_prepend(v_host_username, v_local_names)) n(name)
    ) then
      raise exception using errcode = '23505', message = 'DUPLICATE_LOCAL_USERNAME';
    end if;
  end if;

  perform private.lock_room(p_request_id);

  select r.* into v_room
  from public.rooms r
  where r.id = p_request_id;

  if found then
    if v_room.host_id <> v_user_id then
      raise exception using errcode = '42501', message = 'REQUEST_ID_ALREADY_USED';
    end if;

    select coalesce(jsonb_agg(to_jsonb(p) order by p.created_at asc, p.id asc), '[]'::jsonb)
      into v_players
    from public.players p
    where p.room_id = v_room.id;

    return jsonb_build_object('room', to_jsonb(v_room), 'players', v_players);
  end if;

  -- A new room: one slot of the account's hourly window (after the room lock,
  -- the documented order). Any later failure rolls the slot back.
  perform private.take_action_slot(v_user_id, 'create_room');

  for v_attempt in 1..20 loop
    v_room_code := lpad(((floor(random() * 900000) + 100000)::integer)::text, 6, '0');

    insert into public.rooms(
      id,
      host_id,
      category,
      max_rounds,
      max_players,
      round_duration,
      current_round,
      room_code,
      status,
      used_character_ids,
      game_mode
    )
    values (
      p_request_id,
      v_user_id,
      p_category,
      p_max_rounds,
      p_max_players,
      p_round_duration,
      0,
      v_room_code,
      'waiting',
      '[]'::jsonb,
      p_game_mode
    )
    on conflict (room_code) do nothing
    returning * into v_room;

    exit when v_room.id is not null;
  end loop;

  if v_room.id is null then
    raise exception using errcode = 'P0001', message = 'ROOM_CODE_GENERATION_FAILED';
  end if;

  insert into public.players(
    room_id,
    user_id,
    username,
    score,
    is_host,
    is_online,
    last_seen_at,
    avatar_id
  )
  values (
    v_room.id,
    v_user_id,
    v_host_username,
    0,
    true,
    true,
    now(),
    v_host_avatar_id
  );

  if p_game_mode = 'local' and cardinality(v_local_names) > 0 then
    insert into public.players(
      room_id,
      user_id,
      username,
      score,
      is_host,
      is_online,
      last_seen_at,
      avatar_id,
      created_at
    )
    select
      v_room.id,
      gen_random_uuid(),
      btrim(n.name),
      0,
      false,
      true,
      now(),
      case
        when v_local_avatar_ids[n.ord::integer] ~ '^a[0-9]{2}$'
          then v_local_avatar_ids[n.ord::integer]
        else null
      end,
      now() + n.ord * interval '1 millisecond'
    from unnest(v_local_names) with ordinality n(name, ord)
    order by n.ord;
  end if;

  select coalesce(jsonb_agg(to_jsonb(p) order by p.created_at asc, p.id asc), '[]'::jsonb)
    into v_players
  from public.players p
  where p.room_id = v_room.id;

  return jsonb_build_object('room', to_jsonb(v_room), 'players', v_players);
end;
$$;

-- ---------------------------------------------------------------------------
-- 4. Stale cleanup: 300 s floor in waiting rooms
-- ---------------------------------------------------------------------------

-- Latest definition is 20261230000000_presence_lock_order.sql. Only the
-- waiting-room floor is new. Signature, default and grants unchanged.
create or replace function public.mark_stale_players_offline(p_room_id uuid, p_stale_seconds integer default 60)
returns integer
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_updated_count integer;
  v_mode text;
  v_status text;
  v_stale_seconds integer;
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  if p_stale_seconds is null or p_stale_seconds < 15 or p_stale_seconds > 3600 then
    raise exception using errcode = '22023', message = 'INVALID_STALE_SECONDS';
  end if;

  -- The app heartbeats every 25 s; never treat less than 60 s as stale.
  v_stale_seconds := greatest(p_stale_seconds, 60);

  perform private.lock_room(p_room_id);

  select r.game_mode, r.status into v_mode, v_status
  from public.rooms r
  where r.id = p_room_id;

  if not found then
    raise exception using errcode = 'P0002', message = 'ROOM_NOT_FOUND';
  end if;

  if v_mode <> 'online' then
    raise exception using errcode = '42501', message = 'ONLINE_ROOM_REQUIRED';
  end if;

  if not exists (
    select 1
    from public.players m
    where m.room_id = p_room_id
      and m.user_id = v_user_id
      and m.is_online is true
  ) then
    raise exception using errcode = '42501', message = 'ROOM_MEMBER_REQUIRED';
  end if;

  if v_status = 'finished' then
    return 0;
  end if;

  -- In a waiting room the host leaves the app to share the code; never treat
  -- less than 300 s as stale there.
  if v_status = 'waiting' then
    v_stale_seconds := greatest(v_stale_seconds, 300);
  end if;

  update public.players p
  set is_online = false,
      last_seen_at = now()
  where p.room_id = p_room_id
    and p.is_online is true
    and greatest(
          p.last_seen_at,
          (select pp.last_seen_at from private.player_presence pp where pp.player_id = p.id)
        ) < now() - make_interval(secs => v_stale_seconds);

  get diagnostics v_updated_count = row_count;
  return v_updated_count;
end;
$$;

-- Latest definition is 20261229000000_backend_easy_fixes.sql. Each room's
-- status is read under its lock and a waiting room gets the 300 s floor;
-- everything else is unchanged.
create or replace function public.mark_stale_players_offline(p_stale_seconds integer default 60)
returns integer
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_stale_seconds integer;
  v_room_seconds integer;
  v_room_status text;
  v_room_id uuid;
  v_room_count integer;
  v_updated_count integer := 0;
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  if p_stale_seconds is null or p_stale_seconds < 15 or p_stale_seconds > 3600 then
    raise exception using errcode = '22023', message = 'INVALID_STALE_SECONDS';
  end if;

  v_stale_seconds := greatest(p_stale_seconds, 60);

  for v_room_id in
    select r.id
    from public.rooms r
    where r.game_mode = 'online'
      and r.status in ('waiting', 'active')
      and exists (
        select 1
        from public.players m
        where m.room_id = r.id
          and m.user_id = v_user_id
          and m.is_online is true
      )
    order by r.id
  loop
    perform private.lock_room(v_room_id);

    select r.status into v_room_status
    from public.rooms r
    where r.id = v_room_id;

    v_room_seconds := case
      when v_room_status = 'waiting' then greatest(v_stale_seconds, 300)
      else v_stale_seconds
    end;

    -- Re-checked under the lock.
    update public.players p
    set is_online = false,
        last_seen_at = now()
    where p.room_id = v_room_id
      and p.is_online is true
      and greatest(
            p.last_seen_at,
            (select pp.last_seen_at from private.player_presence pp where pp.player_id = p.id)
          ) < now() - make_interval(secs => v_room_seconds)
      and exists (
        select 1
        from public.rooms r
        where r.id = v_room_id
          and r.game_mode = 'online'
          and r.status in ('waiting', 'active')
      )
      and exists (
        select 1
        from public.players m
        where m.room_id = v_room_id
          and m.user_id = v_user_id
          and m.is_online is true
      );

    get diagnostics v_room_count = row_count;
    v_updated_count := v_updated_count + v_room_count;
  end loop;

  return v_updated_count;
end;
$$;

-- ---------------------------------------------------------------------------
-- 5. The word when the imposter is gone
-- ---------------------------------------------------------------------------

-- Latest definition is 20261116000300_timestamptz_columns.sql. Only the word
-- rule changes: `caller <> imposter` was null (word hidden) for everybody
-- once the imposter's seat was deleted. The caller's seat is never null here
-- (the round requires a participant seat), and a live imposter still equals
-- itself, so nothing widens for them.
CREATE OR REPLACE FUNCTION public.get_round_for_player_v2(p_round_id uuid) RETURNS TABLE(id uuid, room_id uuid, character_id uuid, round_number integer, phase text, phase_end_time timestamp with time zone, imposter_revealed boolean, imposter_player_id uuid, created_at timestamp with time zone, participant_ids uuid[])
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
  with caller as (
    select auth.uid() as user_id
  ),
  visible_round as (
    select
      r.*,
      rm.game_mode,
      (
        select p.id
        from public.round_participants rp
        join public.players p on p.id = rp.player_id
        cross join caller c
        where rp.round_id = r.id
          and p.user_id = c.user_id
        order by p.created_at asc, p.id asc
        limit 1
      ) as caller_player_id,
      (
        select array_agg(rp.player_id order by rp.created_at asc, rp.player_id asc)
        from public.round_participants rp
        where rp.round_id = r.id
      ) as participant_ids
    from public.rounds r
    join public.rooms rm on rm.id = r.room_id
    cross join caller c
    where r.id = p_round_id
      and c.user_id is not null
      and exists (
        select 1
        from public.round_participants rp
        join public.players p on p.id = rp.player_id
        where rp.round_id = r.id
          and p.user_id = c.user_id
      )
  )
  select
    vr.id,
    vr.room_id,
    case
      when vr.phase = 'results' then vr.character_id
      when vr.game_mode = 'online'
       and vr.caller_player_id is not null
       and vr.caller_player_id is distinct from vr.imposter_player_id then vr.character_id
      else null
    end as character_id,
    vr.round_number,
    vr.phase,
    vr.phase_end_time as phase_end_time,
    (coalesce(vr.imposter_revealed, false) or vr.phase = 'results') as imposter_revealed,
    case
      when vr.phase = 'results' then vr.imposter_player_id
      when vr.game_mode = 'online'
       and vr.caller_player_id = vr.imposter_player_id then vr.imposter_player_id
      else null
    end as imposter_player_id,
    vr.created_at as created_at,
    coalesce(vr.participant_ids, array[]::uuid[]) as participant_ids
  from visible_round vr;
$$;

-- ---------------------------------------------------------------------------
-- 6. Accepting a rematch again after a lost reply
-- ---------------------------------------------------------------------------

-- Latest definition is 20270106000000_player_reports.sql. Only the accepted
-- replay block is new: under the room lock (invite row -> room, as the join
-- core already takes them), an accepted invite whose caller sits online in the
-- started Online room gets the join core's {room, player} shape back. The
-- suspension check is the join core's; the block check still applies only to
-- invites not yet accepted, as before. Anything else goes the old way (so a
-- missing or offline seat still gets ROOM_ALREADY_STARTED).
create or replace function public.respond_rematch_invite(
  p_room_id uuid,
  p_accept boolean
)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_user_id uuid := (select auth.uid());
  v_invite public.room_invites%rowtype;
  v_room public.rooms%rowtype;
  v_seat public.players%rowtype;
  v_room_code text;
  v_avatar_id text;
  v_previous_name text;
  v_name text;
  v_result jsonb;
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  select i.* into v_invite
  from public.room_invites i
  where i.room_id = p_room_id
    and i.user_id = v_user_id
  for update;

  if not found then
    raise exception using errcode = 'P0002', message = 'INVITE_NOT_FOUND';
  end if;

  if not coalesce(p_accept, false) then
    update public.room_invites i
    set status = 'declined', responded_at = now()
    where i.room_id = p_room_id and i.user_id = v_user_id;
    return null;
  end if;

  if v_invite.status <> 'accepted' and exists (
    select 1
    from private.rematch_invite_origins o
    join public.user_blocks b
      on (b.blocker_id = o.inviter_id and b.blocked_id = v_user_id)
      or (b.blocker_id = v_user_id and b.blocked_id = o.inviter_id)
    where o.room_id = p_room_id and o.user_id = v_user_id
  ) then
    raise exception using errcode = 'P0002', message = 'INVITE_NOT_FOUND';
  end if;

  -- The reply to an earlier accept was lost and the game has started since.
  if v_invite.status = 'accepted' then
    perform private.lock_room(p_room_id);

    select r.* into v_room
    from public.rooms r
    where r.id = p_room_id;

    if v_room.status = 'active' and v_room.game_mode = 'online' then
      select p.* into v_seat
      from public.players p
      where p.room_id = p_room_id
        and p.user_id = v_user_id
        and p.is_online is true;

      if found then
        perform private.assert_not_suspended(v_user_id);
        return jsonb_build_object(
          'room', to_jsonb(v_room),
          'player', to_jsonb(v_seat)
        );
      end if;
    end if;
  end if;

  select r.room_code into v_room_code
  from public.rooms r
  where r.id = p_room_id;

  select p.avatar_id, p.username into v_avatar_id, v_previous_name
  from public.players p
  where p.room_id = v_invite.previous_room_id
    and p.user_id = v_user_id
  order by p.created_at desc
  limit 1;

  v_name := v_invite.username;
  if private.has_blocked_text(v_name)
     or (v_name = 'Player' and private.has_blocked_text(v_previous_name)) then
    perform private.lock_room(p_room_id);
    select p.username into v_name
    from public.players p
    where p.room_id = p_room_id and p.user_id = v_user_id
      and not private.has_blocked_text(p.username);

    v_name := coalesce(v_name, private.available_room_name(p_room_id, 'Player'));
  end if;

  -- The join core checks waiting status, capacity and unique usernames.
  v_result := private.join_room_core(v_room_code, v_name, v_avatar_id);

  update public.room_invites i
  set status = 'accepted', responded_at = now()
  where i.room_id = p_room_id and i.user_id = v_user_id;

  return v_result;
end;
$function$;

-- Unchanged ACL (CREATE OR REPLACE keeps it), restated.
revoke all on function public.respond_rematch_invite(uuid, boolean) from public, anon, authenticated, service_role;
grant execute on function public.respond_rematch_invite(uuid, boolean) to authenticated, postgres;

-- ---------------------------------------------------------------------------
-- 7. Friend display names
-- ---------------------------------------------------------------------------

-- Latest definition is 20270105000000_rewards_and_frames.sql. A candidate must
-- also pass private.is_safe_display_name (as player names must), so an unsafe
-- display_name falls back to username, then 'Player'. A blocked candidate
-- still shows as 'Player', as before.
create or replace function private.friend_person(p_user_id uuid, p_meta jsonb)
returns jsonb
language sql
stable
set search_path to ''
as $$
  select jsonb_build_object(
    'user_id', p_user_id,
    'display_name', coalesce(
      (
        select case when private.has_blocked_text(c.name) then 'Player' else c.name end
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
          and private.is_safe_display_name(c.name)
        order by c.ord
        limit 1
      ),
      'Player'
    ),
    'avatar_id', appearance.avatar_id,
    'frame_id', appearance.frame_id
  )
  from lateral private.reward_appearance(p_user_id,
    case when jsonb_typeof(p_meta) = 'object'
          and jsonb_typeof(p_meta -> 'avatar_id') = 'string'
          and (p_meta ->> 'avatar_id') ~ '^a[0-9]{2}$'
         then p_meta ->> 'avatar_id' end,
    pg_catalog.statement_timestamp()) appearance;
$$;

-- ---------------------------------------------------------------------------
-- 8. At most 20 paid games a day
-- ---------------------------------------------------------------------------

-- Latest definition is 20270107000000_seasons.sql. Only the pay rule changes:
-- once 20 of the account's games of that Cairo day are settled, later ones are
-- settled with 0 coins. Weekend credit and the daily opening are unchanged.
create or replace function private.settle_season(p_user_id uuid, p_now timestamptz, p_today date)
returns jsonb
language plpgsql
set search_path to ''
as $$
declare
  v_opened boolean;
  v_claim record;
  v_weekend date;
  v_credit boolean;
  v_pay integer;
  v_coins integer := 0;
  v_steps integer := 0;
  v_milestones jsonb := '[]';
  v_road text;
  v_award record;
begin
  if p_today >= date '2027-01-01' then
    insert into private.season_openings (user_id, opened_on)
    values (p_user_id, p_today)
    on conflict (user_id, opened_on) do nothing;
    v_opened := found;
  end if;

  for v_claim in
    select c.room_id, c.played_on, c.winner
    from (
      select null::uuid as room_id, p_today as played_on, false as winner, '-infinity'::timestamptz as finished_at
      where v_opened
      union all
      select r.room_id, r.played_on, r.winner, r.finished_at
      from private.season_receipts r
      where r.user_id = p_user_id and r.coins_paid is null and r.finished_at <= p_now
    ) c
    order by c.finished_at, c.room_id
  loop
    if v_claim.room_id is null then
      v_pay := 3;
      v_credit := true;
    else
      select case when count(*) >= 20 then 0
        when count(*) < 3 then (case when v_claim.winner then 5 else 3 end)
        else (case when v_claim.winner then 2 else 1 end) end
      into v_pay
      from private.season_receipts r
      where r.user_id = p_user_id and r.played_on = v_claim.played_on and r.coins_paid is not null;

      v_credit := false;
      if extract(isodow from v_claim.played_on) between 4 and 6 then
        v_weekend := v_claim.played_on - (extract(isodow from v_claim.played_on)::integer - 4);
        select count(*) < 2 into v_credit
        from private.season_receipts r
        where r.user_id = p_user_id and r.played_on between v_weekend and v_weekend + 2
          and r.coins_paid is not null and r.weekend_credit;
      end if;

      update private.season_receipts r
      set coins_paid = v_pay, weekend_credit = v_credit
      where r.user_id = p_user_id and r.room_id = v_claim.room_id and r.coins_paid is null;
      if not found then continue; end if;
    end if;

    v_coins := v_coins + v_pay;
    if v_credit then
      v_road := private.next_season_road(p_user_id, p_today);
      if v_road is not null then
        select * into v_award from private.advance_season_road(p_user_id, v_road, p_now);
        v_steps := v_steps + 1;
        v_coins := v_coins + v_award.coins;
        if v_award.milestone is not null then
          v_milestones := v_milestones || jsonb_build_array(
            jsonb_build_object('season_id', v_road, 'step', v_award.milestone)
          );
        end if;
      end if;
    end if;
  end loop;

  if v_coins > 0 then
    update private.season_accounts a set coins = a.coins + v_coins where a.user_id = p_user_id;
  end if;
  return jsonb_build_object('coins', v_coins, 'steps', v_steps, 'milestones', v_milestones);
end;
$$;

-- ---------------------------------------------------------------------------
-- 9. A new Online host takes part in the open round
-- ---------------------------------------------------------------------------

-- Latest definition is 20261230000000_presence_lock_order.sql. Only the choice
-- of the new host changes: in an active room whose latest round is not in
-- results, online participants of that round come first (oldest first). The
-- round and its participants are only read (no row lock), under the room lock
-- every round writer takes, so the lock order is unchanged. Same signature,
-- so security definer settings and grants are kept.
CREATE OR REPLACE FUNCTION public.reconcile_room_after_presence_change(p_room_id uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_mode text;
  v_status text;
  v_online_count integer;
  v_has_online_host boolean;
  v_new_host_player_id uuid;
  v_new_host_user_id uuid;
  v_round_id uuid;
  v_round_phase text;
begin
  if p_room_id is null then
    return;
  end if;

  select r.game_mode, r.status
    into v_mode, v_status
  from public.rooms r
  where r.id = p_room_id;

  if not found or v_mode <> 'online' or v_status = 'finished' then
    return;
  end if;

  perform private.lock_room(p_room_id);

  select r.game_mode, r.status
    into v_mode, v_status
  from public.rooms r
  where r.id = p_room_id;

  if not found or v_mode <> 'online' or v_status = 'finished' then
    return;
  end if;

  select count(*)
    into v_online_count
  from public.players p
  where p.room_id = p_room_id
    and p.is_online is true;

  if v_online_count = 0 then
    update public.rooms
    set status = 'finished'
    where id = p_room_id
      and status <> 'finished';
    return;
  end if;

  select exists (
    select 1
    from public.players p
    where p.room_id = p_room_id
      and p.is_online is true
      and p.is_host is true
  ) into v_has_online_host;

  if v_has_online_host then
    return;
  end if;

  -- A seat that came back mid-round is not in round_participants and gets no
  -- round in the app, so it could not move the round on as host.
  if v_status = 'active' then
    select rd.id, rd.phase
      into v_round_id, v_round_phase
    from public.rounds rd
    where rd.room_id = p_room_id
    order by rd.round_number desc
    limit 1;

    if v_round_id is not null and v_round_phase is distinct from 'results' then
      select p.id, p.user_id
        into v_new_host_player_id, v_new_host_user_id
      from public.players p
      where p.room_id = p_room_id
        and p.is_online is true
        and exists (
          select 1
          from public.round_participants rp
          where rp.round_id = v_round_id
            and rp.player_id = p.id
        )
      order by p.created_at asc, p.id asc
      limit 1;
    end if;
  end if;

  if v_new_host_player_id is null then
    select p.id, p.user_id
      into v_new_host_player_id, v_new_host_user_id
    from public.players p
    where p.room_id = p_room_id
      and p.is_online is true
    order by p.created_at asc, p.id asc
    limit 1;
  end if;

  update public.players p
  set is_host = (p.id = v_new_host_player_id)
  where p.room_id = p_room_id
    and p.is_host is distinct from (p.id = v_new_host_player_id);

  update public.rooms r
  set host_id = v_new_host_user_id
  where r.id = p_room_id;
end;
$$;

revoke all on function private.friend_person(uuid, jsonb) from public, anon, authenticated, service_role;
revoke all on function private.settle_season(uuid, timestamptz, date) from public, anon, authenticated, service_role;

notify pgrst, 'reload schema';
