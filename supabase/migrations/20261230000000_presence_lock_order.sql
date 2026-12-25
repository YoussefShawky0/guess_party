-- 014 Presence lock order.
--
-- The stress harness found deadlocks between a client presence UPDATE and
-- other presence writers. The client statement
--   UPDATE players SET is_online = ..., last_seen_at = ... WHERE ...
-- locked its players row first, then enforce_room_capacity took rooms FOR
-- UPDATE, then the AFTER trigger's reconcile took the room advisory lock and
-- updated other players rows. Every other writer goes advisory -> rooms ->
-- players. This migration makes the client statement take the advisory lock of
-- each of the caller's unfinished rooms, in room id order, before it locks any
-- row, without changing the client.
--
-- Lock order after this migration, for any room that is not finished:
--   room advisory lock (several rooms: always in room id order)
--   -> rooms row (FOR UPDATE) -> rounds row -> players rows
--   -> round_revisions / presence / invite rows.
-- Single-room writers: join_room, create_room, start_game, create_next_round,
-- advance_to_voting, finalize_voting, finish_game, extend_local_role_reveal,
-- the room-scoped mark_stale_players_offline, invite_friend_to_room,
-- respond_friend_room_invite (room, then accounts, then join_room re-entering
-- the room) and reconcile all start with private.lock_room. Multi-room writers
-- take rooms in id order: the client statement trigger below, the global
-- mark_stale_players_offline and delete_current_account (fixed below). No
-- path holds one room's lock while waiting for another room out of order.
--
-- Finished rooms are not pre-locked (they pile up per user). That is safe
-- because, after this migration, nothing that holds a finished room's lock
-- waits for a players row: reconcile and the room-scoped stale cleanup return
-- before touching players, finalize_voting refuses, join_room and start_game
-- raise. 'finished' is terminal, so an unlocked read of it cannot go stale.
--
-- Also: finalize_voting, votes and hints are refused once the room is finished
-- (P0001 ROOM_FINISHED, which the app maps), except that an already finalized
-- round still answers already_finalized. set_room_cup waits up to 250 ms for
-- the room lock instead of giving up at once, so the brief locks heartbeats now
-- take do not make it refuse more often than before.
--
-- Idempotent.

-- ---------------------------------------------------------------------------
-- 1. Room locks before any players row lock
-- ---------------------------------------------------------------------------

-- Advisory lock (same key as private.lock_room) for each unfinished room the
-- user has a players row in, in room id order. Advisory only: every writer of a
-- room's players rows or rooms row already holds this lock, so it alone gives
-- the order, without writing a lock marker into each rooms row on every
-- heartbeat. Callers that write go on to take rooms FOR UPDATE themselves.
create or replace function private.lock_user_rooms(p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_room_id uuid;
begin
  if p_user_id is null then
    return;
  end if;

  for v_room_id in
    select distinct p.room_id
    from public.players p
    join public.rooms r on r.id = p.room_id
    where p.user_id = p_user_id
      and r.status is distinct from 'finished'
    order by p.room_id
  loop
    perform pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended(v_room_id::text, 0)
    );
  end loop;
end;
$$;

-- The client entry point: only the caller's own rooms.
create or replace function private.lock_caller_rooms()
returns void
language sql
security definer
set search_path = ''
as $$
  select private.lock_user_rooms((select auth.uid()));
$$;

-- BEFORE ... FOR EACH STATEMENT runs before the statement reads or locks any
-- row. A statement trigger cannot see the target rows, so it locks every room
-- the caller could be updating. SECURITY INVOKER so current_user separates
-- PostgREST clients from trusted callers: definer RPCs (join_room,
-- mark_stale_players_offline, delete_current_account, ...) already hold their
-- room lock and must not take other rooms here out of order.
--
-- Waiting here does not make the UPDATE act on a stale row. The statement's
-- snapshot was taken before the wait, so rows the lock holder changed look old
-- to the scan; but when the UPDATE reaches such a row, PostgreSQL finds it
-- updated by a committed transaction, re-reads the latest version, re-checks
-- the WHERE clause on it (EvalPlanQual, READ COMMITTED) and updates and passes
-- that latest version to the row triggers. The row triggers' own queries take
-- fresh snapshots.
create or replace function private.lock_rooms_before_client_presence()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    perform private.lock_caller_rooms();
  end if;

  return null;
end;
$$;

revoke execute on function private.lock_user_rooms(uuid) from public, anon, authenticated, service_role;
revoke execute on function private.lock_caller_rooms() from public, anon, authenticated, service_role;
revoke execute on function private.lock_rooms_before_client_presence() from public, anon, authenticated, service_role;
grant execute on function private.lock_user_rooms(uuid) to postgres;
-- The invoker trigger calls it as the client role.
grant execute on function private.lock_caller_rooms() to authenticated, postgres;
grant execute on function private.lock_rooms_before_client_presence() to postgres;

drop trigger if exists trigger_lock_rooms_before_presence on public.players;
create trigger trigger_lock_rooms_before_presence
before update of is_online on public.players
for each statement
execute function private.lock_rooms_before_client_presence();

-- ---------------------------------------------------------------------------
-- 2. Finished and local rooms: no room lock after a players row lock
-- ---------------------------------------------------------------------------

-- Only definition: 20260712000100_production_schema.sql. The unlocked
-- pre-check returns for finished and Shared-Device rooms before taking the
-- room lock (both are final: status never leaves 'finished', game_mode never
-- changes). Everything else is unchanged and re-checked under the lock.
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

  select p.id, p.user_id
    into v_new_host_player_id, v_new_host_user_id
  from public.players p
  where p.room_id = p_room_id
    and p.is_online is true
  order by p.created_at asc, p.id asc
  limit 1;

  update public.players p
  set is_host = (p.id = v_new_host_player_id)
  where p.room_id = p_room_id
    and p.is_host is distinct from (p.id = v_new_host_player_id);

  update public.rooms r
  set host_id = v_new_host_user_id
  where r.id = p_room_id;
end;
$$;

-- Latest definition is 20261229000000_backend_easy_fixes.sql. A finished room
-- is left alone (0 rows): reconcile ignores it anyway, and updating its
-- players under the room lock would be the one remaining lock-then-row path.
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

-- ---------------------------------------------------------------------------
-- 3. Account deletion takes its rooms first
-- ---------------------------------------------------------------------------

-- Only definition: 20260718211131_account_deletion.sql. It updated the
-- caller's players rows in several rooms in row order (row lock before room
-- lock, rooms in any order). It now locks the unfinished rooms in id order
-- first, and no longer marks rows in finished rooms offline (they are deleted
-- two statements later and reconcile ignores finished rooms), so it takes no
-- finished room's row lock either. Same signature, search_path and grants.
create or replace function public.delete_current_account()
returns void
language plpgsql
security definer
set search_path = pg_catalog, public, auth
as $$
declare
  v_user_id uuid := (select auth.uid());
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  perform private.lock_user_rooms(v_user_id);

  -- Mark memberships offline first so the existing presence trigger can
  -- migrate host authority or finish empty rooms before rows are removed.
  update public.players
  set is_online = false,
      last_seen_at = now()
  where user_id = v_user_id
    and is_online is true
    and exists (
      select 1 from public.rooms r
      where r.id = players.room_id
        and r.status is distinct from 'finished'
    );

  -- Child gameplay/chat/moderation rows are removed by their existing player
  -- foreign-key cascades. Room rows remain and are reconciled by presence.
  delete from public.players
  where user_id = v_user_id;

  -- This is the only Auth deletion operation and preserves no reusable UID.
  delete from auth.users
  where id = v_user_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- 4. set_room_cup: short wait instead of an immediate refusal
-- ---------------------------------------------------------------------------

-- Only definition: 20261225000000_group_cup.sql. pg_try_advisory_xact_lock
-- refused whenever any transaction held the room lock, and heartbeats now hold
-- it for a few milliseconds every 25 s. Waiting at most 250 ms for it is never
-- worse than not waiting. Gameplay never takes cup locks, so waiting here while
-- holding them cannot form a cycle with gameplay; account deletion, which can,
-- is cut off by the same timeout. Everything else is unchanged.
create or replace function public.set_room_cup(p_room_id uuid, p_cup_id uuid)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_me uuid := (select auth.uid());
  v_cup_end timestamptz;
  v_chosen_at timestamptz;
  v_lock_timeout text := pg_catalog.current_setting('lock_timeout');
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  -- Precheck before taking any locks, then recheck against concurrent start.
  if not exists (
    select 1 from public.rooms r where r.id = p_room_id
      and r.status = 'waiting' and r.game_mode = 'online'
  ) or not private.is_current_host(p_room_id, v_me) then
    raise exception using errcode = 'P0001', message = 'CUP_ROOM_LOCKED';
  end if;

  perform private.lock_cup_account(v_me);
  if p_cup_id is not null then
    select c.ends_at into v_cup_end from public.cups c
    where c.id = p_cup_id and c.ends_at > pg_catalog.clock_timestamp()
      and exists (
        select 1 from public.cup_members m
        where m.cup_id = c.id and m.user_id = v_me and m.left_at is null
      )
    for no key update;
    if not found or v_cup_end <= pg_catalog.clock_timestamp() then
      raise exception using errcode = 'P0001', message = 'CUP_NOT_FOUND';
    end if;
  end if;

  -- Same advisory key as private.lock_room, without its rooms FOR UPDATE.
  -- Taken only after the cup locks, and bounded, so gameplay never waits for
  -- a sync and a busy room still answers CUP_ROOM_LOCKED promptly.
  begin
    perform pg_catalog.set_config('lock_timeout', '250ms', true);
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_room_id::text, 0));
    perform pg_catalog.set_config('lock_timeout', v_lock_timeout, true);
  exception when lock_not_available then
    raise exception using errcode = 'P0001', message = 'CUP_ROOM_LOCKED';
  end;

  -- Read in a separate statement to see a start that committed before the
  -- advisory lock was acquired.
  if not exists (
    select 1 from public.rooms r where r.id = p_room_id
      and r.status = 'waiting' and r.game_mode = 'online'
  ) or not private.is_current_host(p_room_id, v_me) then
    raise exception using errcode = 'P0001', message = 'CUP_ROOM_LOCKED';
  end if;

  v_chosen_at := pg_catalog.clock_timestamp();
  if v_cup_end <= v_chosen_at then
    raise exception using errcode = 'P0001', message = 'CUP_NOT_FOUND';
  end if;
  if p_cup_id is null then
    delete from public.cup_rooms cr where cr.room_id = p_room_id;
  else
    insert into public.cup_rooms (room_id, cup_id, chosen_at)
    values (p_room_id, p_cup_id, v_chosen_at)
    on conflict (room_id) do update set cup_id = excluded.cup_id, chosen_at = excluded.chosen_at;
  end if;
  return public.get_room_cup(p_room_id);
exception when foreign_key_violation then
  if exists (select 1 from public.rooms r where r.id = p_room_id) then
    raise;
  end if;
  raise exception using errcode = 'P0001', message = 'CUP_ROOM_LOCKED';
end;
$$;

-- ---------------------------------------------------------------------------
-- 5. No scoring, votes or hints after the game ended
-- ---------------------------------------------------------------------------

-- Latest definition is 20261229000000_backend_easy_fixes.sql. Adds the
-- ROOM_FINISHED refusal after the already-finalized answer. finish_game takes
-- the same room lock, so the check cannot race it.
CREATE OR REPLACE FUNCTION public.finalize_voting(p_round_id uuid, p_reason text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_user_id uuid := (select auth.uid());
  v_round public.rounds%rowtype;
  v_room public.rooms%rowtype;
  v_required_count integer;
  v_submitted_count integer;
  v_top_votes integer := 0;
  v_top_target_count integer := 0;
  v_imposter_votes integer := 0;
  v_imposter_caught boolean := false;
  v_scores jsonb;
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  if p_reason not in ('all_votes', 'timer', 'host_skip') then
    raise exception using errcode = '22023', message = 'INVALID_FINALIZE_REASON';
  end if;

  select r.* into v_round
  from public.rounds r
  where r.id = p_round_id;

  if not found then
    raise exception using errcode = 'P0002', message = 'ROUND_NOT_FOUND';
  end if;

  perform private.lock_room(v_round.room_id);

  select r.* into v_round
  from public.rounds r
  where r.id = p_round_id
  for update;

  select rm.* into v_room
  from public.rooms rm
  where rm.id = v_round.room_id;

  if not private.is_current_host(v_room.id, v_user_id) then
    raise exception using errcode = '42501', message = 'HOST_REQUIRED';
  end if;

  if v_round.scores_finalized_at is not null then
    select coalesce(jsonb_object_agg(p.id::text, coalesce(p.score, 0)), '{}'::jsonb)
      into v_scores
    from public.round_participants rp
    join public.players p on p.id = rp.player_id
    where rp.round_id = p_round_id;

    return jsonb_build_object(
      'round_id', p_round_id,
      'phase', v_round.phase,
      'scores', v_scores,
      'already_finalized', true
    );
  end if;

  -- Scores are final once the game has ended.
  if v_room.status = 'finished' then
    raise exception using errcode = 'P0001', message = 'ROOM_FINISHED';
  end if;

  if v_round.phase <> 'voting' then
    raise exception using errcode = 'P0001', message = 'VOTING_PHASE_REQUIRED';
  end if;

  if v_room.game_mode = 'online' then
    select count(*) into v_required_count
    from public.round_participants rp
    join public.players p on p.id = rp.player_id
    where rp.round_id = p_round_id
      and p.is_online is true;

    select count(*) into v_submitted_count
    from public.votes v
    join public.players p on p.id = v.voter_player_id
    where v.round_id = p_round_id
      and p.is_online is true
      and exists (
        select 1
        from public.round_participants rp
        where rp.round_id = p_round_id
          and rp.player_id = v.voter_player_id
      );
  else
    select count(*) into v_required_count
    from public.round_participants rp
    where rp.round_id = p_round_id;

    select count(*) into v_submitted_count
    from public.votes v
    where v.round_id = p_round_id
      and exists (
        select 1
        from public.round_participants rp
        where rp.round_id = p_round_id
          and rp.player_id = v.voter_player_id
      );
  end if;

  if p_reason = 'all_votes' and v_submitted_count < v_required_count then
    raise exception using errcode = 'P0001', message = 'VOTES_INCOMPLETE';
  end if;

  select coalesce(max(c.vote_count), 0)
    into v_top_votes
  from (
    select v.voted_player_id, count(*)::integer as vote_count
    from public.votes v
    where v.round_id = p_round_id
    group by v.voted_player_id
  ) c;

  select count(*)
    into v_top_target_count
  from (
    select v.voted_player_id, count(*)::integer as vote_count
    from public.votes v
    where v.round_id = p_round_id
    group by v.voted_player_id
  ) c
  where c.vote_count = v_top_votes
    and v_top_votes > 0;

  select count(*)::integer
    into v_imposter_votes
  from public.votes v
  where v.round_id = p_round_id
    and v.voted_player_id = v_round.imposter_player_id;

  v_imposter_caught :=
    v_top_votes > 0
    and v_top_target_count = 1
    and v_imposter_votes = v_top_votes;

  update public.players p
  set score = coalesce(p.score, 0)
    + case
        -- The imposter never earns the "found the imposter" points.
        when p.id is distinct from v_round.imposter_player_id
         and exists (
          select 1
          from public.votes v
          where v.round_id = p_round_id
            and v.voter_player_id = p.id
            and v.voted_player_id = v_round.imposter_player_id
        ) then 10
        else 0
      end
    + case
        when p.id = v_round.imposter_player_id
         and not v_imposter_caught then 20
        else 0
      end
  where exists (
    select 1
    from public.round_participants rp
    where rp.round_id = p_round_id
      and rp.player_id = p.id
  );

  update public.rounds r
  set phase = 'results',
      phase_end_time = now() + interval '30 seconds',
      imposter_revealed = true,
      scores_finalized_at = now()
  where r.id = p_round_id
  returning * into v_round;

  select coalesce(jsonb_object_agg(p.id::text, coalesce(p.score, 0)), '{}'::jsonb)
    into v_scores
  from public.round_participants rp
  join public.players p on p.id = rp.player_id
  where rp.round_id = p_round_id;

  return jsonb_build_object(
    'round_id', p_round_id,
    'phase', 'results',
    'scores', v_scores,
    'already_finalized', false
  );
end;
$$;

-- The round's phase and its room's status after FOR SHARE on the round row
-- (the same lock as private.lock_round_phase, which stays for compatibility).
-- The room row is read, not locked: a vote that commits just before
-- finish_game cannot score, because finalize_voting now refuses finished rooms.
create or replace function private.lock_round_for_write(
  p_round_id uuid,
  out phase text,
  out room_status text
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  select r.phase, rm.status
    into phase, room_status
  from public.rounds r
  join public.rooms rm on rm.id = r.room_id
  where r.id = p_round_id
  for share of r;
end;
$$;

-- Latest definition is 20261229000000_backend_easy_fixes.sql. Client writes
-- into a finished room are refused first; the phase rule is unchanged.
create or replace function private.guard_round_phase_write()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_round record;
begin
  select l.phase, l.room_status into v_round
  from private.lock_round_for_write(new.round_id) l;

  if current_user in ('anon', 'authenticated') then
    if v_round.room_status = 'finished' then
      raise exception using errcode = 'P0001', message = 'ROOM_FINISHED';
    end if;

    if v_round.phase is distinct from tg_argv[0] then
      -- 42501 like the RLS refusal; the message is one the app already maps.
      raise exception using
        errcode = '42501',
        message = case tg_argv[0]
          when 'voting' then 'VOTING_PHASE_REQUIRED'
          else 'HINTS_PHASE_REQUIRED'
        end;
    end if;
  end if;

  return new;
end;
$$;

revoke execute on function private.lock_round_for_write(uuid) from public, anon, authenticated, service_role;
-- The invoker trigger calls it as the writing role.
grant execute on function private.lock_round_for_write(uuid) to authenticated, postgres, service_role;
