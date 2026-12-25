-- 013 Backend easy fixes.
--
-- Small, certain server fixes found in a full backend audit. Every statement is
-- idempotent (create or replace, if [not] exists, guarded publication and
-- constraint changes). Nothing deletes or rewrites live rows. Independent of
-- 20261228000000_chat_questions.sql: send_chat_message, list_chat_messages and
-- the new messages columns are not touched.
--
--  1. Self-votes. votes_check (voter <> target) already rejects them in both
--     modes with 23514, which the app maps to its self-vote message, so the
--     rule stays a constraint (an RLS check runs first and would turn it into
--     a generic 42501). It is re-added NOT VALID only if a database lacks it.
--     finalize_voting never pays the +10 "found the imposter" to the imposter.
--  2. mark_stale_players_offline (both overloads) floors the window at 60 s:
--     the app heartbeats every 25 s and passes 90, so a shorter window only
--     lets one member push live players offline and take the host seat.
--     Values outside 15..3600 (and null) still raise INVALID_STALE_SECONDS.
--     The global overload now locks each room before touching its players.
--  3. A vote or hint whose RLS check passed while finalize_voting or
--     advance_to_voting was committing could land after the scores. Votes and
--     hints now take FOR SHARE on their round row first. FOR SHARE is shared
--     with other voters but conflicts with the FOR UPDATE both phase changes
--     take, so a write either commits before the phase change reads the votes
--     or waits and is refused with the new phase.
--  4. A pure heartbeat (only last_seen_at changes) no longer rewrites the
--     players row, so Realtime sends nothing for it. The stamp goes to
--     private.player_presence; stale cleanup reads the greater of both. Old
--     and new apps send the same UPDATE and keep working.
--  5. supabase_realtime drops characters, hints, rounds and votes: no app
--     listens to them since July 2026 (round_revisions is the signal).
--  6. Drops indexes another index fully covers and adds the missing
--     foreign-key indexes.
--  7. Display names: player names and cup names refuse control, bidi-override
--     and zero-width characters and names that are invisible.
--  8. A rematch no longer invites someone who blocked the host or whom the
--     host blocked.

-- ---------------------------------------------------------------------------
-- 1. Self-votes and finalize_voting
-- ---------------------------------------------------------------------------

do $$
begin
  if not exists (
    select 1 from pg_catalog.pg_constraint c
    where c.conrelid = 'public.votes'::regclass and c.conname = 'votes_check'
  ) then
    set local lock_timeout = '5s';
    -- NOT VALID: enforced for new rows, existing rows are not scanned.
    alter table public.votes
      add constraint votes_check check (voter_player_id <> voted_player_id) not valid;
  end if;
end
$$;

-- Latest definition is 20261116000300_timestamptz_columns.sql. Only the +10
-- case changes. CREATE OR REPLACE keeps the ACL.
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

-- ---------------------------------------------------------------------------
-- 4a. Presence table (needed by the stale cleanup below)
-- ---------------------------------------------------------------------------

-- Latest heartbeat per player, written only by private.touch_player_presence.
-- Not in any publication, so a heartbeat sends no Realtime message. Rows go
-- with their player.
create table if not exists private.player_presence (
  player_id uuid primary key references public.players(id) on delete cascade,
  last_seen_at timestamptz not null
);

alter table private.player_presence enable row level security;
revoke all privileges on table private.player_presence from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------------
-- 2. Stale cleanup: 60 s floor, presence-aware, room locks
-- ---------------------------------------------------------------------------

-- Latest definition is 20261116000200_member_stale_cleanup.sql. Signature,
-- default and grants unchanged.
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

  select r.game_mode into v_mode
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

-- Global overload: same rules, one room at a time in id order. Each room is
-- locked before its players are updated, like every other presence writer,
-- so it cannot deadlock against finalize_voting or another cleanup.
create or replace function public.mark_stale_players_offline(p_stale_seconds integer default 60)
returns integer
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_stale_seconds integer;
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

    -- Re-checked under the lock.
    update public.players p
    set is_online = false,
        last_seen_at = now()
    where p.room_id = v_room_id
      and p.is_online is true
      and greatest(
            p.last_seen_at,
            (select pp.last_seen_at from private.player_presence pp where pp.player_id = p.id)
          ) < now() - make_interval(secs => v_stale_seconds)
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
-- 3. Votes and hints wait for, then respect, a phase change
-- ---------------------------------------------------------------------------
--
-- Lock order. finalize_voting / advance_to_voting: private.lock_room (advisory,
-- then rooms FOR UPDATE), rounds FOR UPDATE, players (scores), rounds UPDATE,
-- round_revisions. A vote or hint: rounds FOR SHARE (this trigger, before the
-- row is written), then its own row, players KEY SHARE (foreign keys), then
-- round_revisions. A writer takes no room lock. A writer that holds FOR SHARE
-- holds nothing the phase change already has, and the phase change cannot
-- reach round_revisions or players before it gets the round, so no cycle
-- exists. FOR SHARE locks are shared, so ten votes at once never wait on each
-- other here, only on the round_revisions row as before.

-- Returns the round's phase after taking FOR SHARE on its row. Definer
-- because clients cannot lock (or even see) active rounds.
create or replace function private.lock_round_phase(p_round_id uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_phase text;
begin
  select r.phase into v_phase
  from public.rounds r
  where r.id = p_round_id
  for share;

  return v_phase;
end;
$$;

-- SECURITY INVOKER so current_user tells client writes (PostgREST) from
-- trusted ones, as private.stamp_client_presence does. Client writes are
-- refused unless the round is still in TG_ARGV[0] after the lock; RLS already
-- required that phase, so nothing RLS allowed in a quiet room is refused.
-- Trusted writers (postgres, service_role) only take the lock.
create or replace function private.guard_round_phase_write()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_phase text;
begin
  v_phase := private.lock_round_phase(new.round_id);

  if current_user in ('anon', 'authenticated')
     and v_phase is distinct from tg_argv[0] then
    -- 42501 like the RLS refusal; the message is one the app already maps.
    raise exception using
      errcode = '42501',
      message = case tg_argv[0]
        when 'voting' then 'VOTING_PHASE_REQUIRED'
        else 'HINTS_PHASE_REQUIRED'
      end;
  end if;

  return new;
end;
$$;

revoke execute on function private.lock_round_phase(uuid) from public, anon, authenticated, service_role;
revoke execute on function private.guard_round_phase_write() from public, anon, authenticated, service_role;
-- The invoker trigger calls the helper as the writing role.
grant execute on function private.lock_round_phase(uuid) to authenticated, postgres, service_role;
grant execute on function private.guard_round_phase_write() to postgres;

drop trigger if exists trigger_guard_vote_phase on public.votes;
create trigger trigger_guard_vote_phase
before insert or update on public.votes
for each row
execute function private.guard_round_phase_write('voting');

drop trigger if exists trigger_guard_hint_phase on public.hints;
create trigger trigger_guard_hint_phase
before insert or update on public.hints
for each row
execute function private.guard_round_phase_write('hints');

-- ---------------------------------------------------------------------------
-- 4b. Heartbeats without Realtime traffic
-- ---------------------------------------------------------------------------

-- Stores the caller's heartbeat for one of their own players.
create or replace function private.touch_player_presence(p_player_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into private.player_presence (player_id, last_seen_at)
  select p.id, now()
  from public.players p
  where p.id = p_player_id
    and p.user_id = (select auth.uid())
  on conflict (player_id) do update
    set last_seen_at = excluded.last_seen_at;
$$;

-- BEFORE UPDATE on players, SECURITY INVOKER (see stamp_client_presence). A
-- client UPDATE that changes nothing but last_seen_at (is_online unchanged:
-- the 25 s heartbeat of every app version) is stored in player_presence and
-- the row is skipped (RETURN NULL): no new row version, no WAL change for
-- Realtime, no AFTER trigger. Its name sorts before
-- trigger_enforce_room_capacity, so the skip also avoids that trigger's
-- rooms FOR UPDATE. Joining, coming back and leaving change is_online and
-- still write players as before.
create or replace function private.absorb_client_heartbeat()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    if (to_jsonb(new) - 'last_seen_at') = (to_jsonb(old) - 'last_seen_at') then
      perform private.touch_player_presence(old.id);
      return null;
    end if;
  end if;

  return new;
end;
$$;

revoke execute on function private.touch_player_presence(uuid) from public, anon, authenticated, service_role;
revoke execute on function private.absorb_client_heartbeat() from public, anon, authenticated, service_role;
grant execute on function private.touch_player_presence(uuid) to authenticated, postgres;
grant execute on function private.absorb_client_heartbeat() to postgres;

drop trigger if exists trigger_absorb_client_heartbeat on public.players;
create trigger trigger_absorb_client_heartbeat
before update on public.players
for each row
execute function private.absorb_client_heartbeat();

-- ---------------------------------------------------------------------------
-- 5. Realtime: only the tables the app listens to
-- ---------------------------------------------------------------------------
-- Listeners in lib: players, rooms, round_revisions, room_invites,
-- friend_room_invites (.stream) and messages (onPostgresChanges).

do $$
declare
  v_table text;
begin
  set local lock_timeout = '5s';

  foreach v_table in array array['characters', 'hints', 'rounds', 'votes'] loop
    if exists (
      select 1
      from pg_catalog.pg_publication_tables ppt
      where ppt.pubname = 'supabase_realtime'
        and ppt.schemaname = 'public'
        and ppt.tablename = v_table
    ) then
      execute format('alter publication supabase_realtime drop table public.%I', v_table);
    end if;
  end loop;
end
$$;

-- ---------------------------------------------------------------------------
-- 6. Indexes
-- ---------------------------------------------------------------------------

-- Each index is dropped only when the index that covers it is present, so a
-- drifted database keeps what it still needs.
do $$
declare
  v_pair record;
begin
  set local lock_timeout = '5s';

  for v_pair in
    select *
    from (values
      -- (round_id, player_id): same as UNIQUE hints_round_player_unique.
      ('idx_hints_player', 'hints_round_player_unique'),
      -- (room_code): same as UNIQUE rooms_room_code_key.
      ('idx_rooms_code', 'rooms_room_code_key'),
      -- (room_id, round_number): same as UNIQUE rounds_room_id_round_number_key.
      ('idx_rounds_room', 'rounds_room_id_round_number_key'),
      -- (round_id): prefix of UNIQUE (round_id, voter_player_id).
      ('idx_votes_round', 'votes_round_id_voter_player_id_key'),
      -- (room_id, muter_player_id): prefix of the primary key.
      ('idx_player_mutes_muter', 'player_mutes_pkey'),
      -- (room_id): prefix of UNIQUE (room_id, user_id).
      ('idx_players_room', 'players_room_id_user_id_key'),
      -- (room_id, is_online): prefix of (room_id, is_online, last_seen_at desc).
      ('idx_players_online', 'idx_players_presence'),
      -- (room_id): prefix of (room_id, created_at).
      ('idx_messages_room_id', 'idx_messages_room_created_at'),
      -- (room_id, round_id, created_at): the same equality prefix and order
      -- (scanned backwards) as (room_id, round_id, created_at desc, id desc),
      -- the index list_chat_messages uses.
      ('idx_messages_room_round_created_at', 'idx_messages_room_round_created_id')
    ) as pairs(dropped, covering)
  loop
    if exists (
      select 1 from pg_catalog.pg_indexes i
      where i.schemaname = 'public' and i.indexname = v_pair.covering
    ) then
      execute format('drop index if exists public.%I', v_pair.dropped);
    end if;
  end loop;
end
$$;

-- Foreign keys without an index make every cascade from the parent a scan.
create index if not exists idx_message_reports_reporter
  on public.message_reports using btree (reporter_player_id);
create index if not exists idx_player_mutes_muter_player
  on public.player_mutes using btree (muter_player_id);
create index if not exists idx_player_mutes_muted_player
  on public.player_mutes using btree (muted_player_id);
create index if not exists idx_room_invites_previous_room
  on public.room_invites using btree (previous_room_id);
create index if not exists idx_rooms_rematch_of
  on public.rooms using btree (rematch_of)
  where rematch_of is not null;

-- ---------------------------------------------------------------------------
-- 7. Display names
-- ---------------------------------------------------------------------------

-- False for control characters (C0, C1), the Arabic letter mark, zero-width
-- space, LRM/RLM, bidi embeddings, overrides and isolates, word joiners,
-- BOM and interlinear marks; also false when nothing visible is left after
-- removing spaces and the remaining invisible characters (ZWNJ, ZWJ, soft
-- hyphen, Hangul fillers, braille blank...). ZWNJ and ZWJ stay allowed inside
-- a name: Persian words and emoji need them. Code points are spelled out
-- because POSIX classes depend on the database locale.
create or replace function private.is_safe_display_name(p_name text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select p_name is not null
    and p_name !~ '[\u0001-\u001f\u007f-\u009f\u061c\u200b\u200e\u200f\u202a-\u202e\u2060-\u2064\u2066-\u2069\ufeff\ufff9-\ufffb]'
    and pg_catalog.regexp_replace(
          p_name,
          '[ \u00a0\u00ad\u034f\u115f\u1160\u1680\u17b4\u17b5\u180e\u2000-\u200a\u200c\u200d\u2028\u2029\u202f\u205f\u2800\u3000\u3164\uffa0]',
          '',
          'g'
        ) <> '';
$$;

-- Every path that writes a name (create_room, join_room, rematch, friend
-- invites) inserts or updates players, so one trigger covers them all. A name
-- that does not change (a rejoin with the same name) is not re-checked.
create or replace function private.validate_player_username()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' then
    if new.username is not distinct from old.username then
      return new;
    end if;
  end if;

  if not private.is_safe_display_name(new.username) then
    raise exception using errcode = '22023', message = 'INVALID_USERNAME';
  end if;

  return new;
end;
$$;

create or replace function private.validate_cup_name()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' then
    if new.name is not distinct from old.name then
      return new;
    end if;
  end if;

  if not private.is_safe_display_name(new.name) then
    raise exception using errcode = 'P0001', message = 'INVALID_CUP_NAME';
  end if;

  return new;
end;
$$;

revoke execute on function private.is_safe_display_name(text) from public, anon, authenticated, service_role;
revoke execute on function private.validate_player_username() from public, anon, authenticated, service_role;
revoke execute on function private.validate_cup_name() from public, anon, authenticated, service_role;
-- The invoker triggers call the helper as postgres (RPCs) or service_role.
grant execute on function private.is_safe_display_name(text) to postgres, service_role;
grant execute on function private.validate_player_username() to postgres;
grant execute on function private.validate_cup_name() to postgres;

drop trigger if exists trigger_validate_player_username on public.players;
create trigger trigger_validate_player_username
before insert or update of username on public.players
for each row
execute function private.validate_player_username();

drop trigger if exists trigger_validate_cup_name on public.cups;
create trigger trigger_validate_cup_name
before insert or update of name on public.cups
for each row
execute function private.validate_cup_name();

-- ---------------------------------------------------------------------------
-- 8. Rematch invites respect blocks
-- ---------------------------------------------------------------------------

-- Latest definition is 20261126000000_player_avatars.sql. Only the invite
-- insert changes. CREATE OR REPLACE keeps the ACL.
create or replace function public.create_rematch(
  p_previous_room_id uuid,
  p_request_id uuid,
  p_category text,
  p_max_rounds integer,
  p_max_players integer,
  p_round_duration integer,
  p_host_username text,
  p_local_names text[] default array[]::text[],
  p_avatar_id text default null,
  p_local_avatar_ids text[] default null
)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_user_id uuid := (select auth.uid());
  v_previous public.rooms%rowtype;
  v_result jsonb;
  v_room_id uuid;
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  select r.* into v_previous
  from public.rooms r
  where r.id = p_previous_room_id;

  if not found then
    raise exception using errcode = 'P0002', message = 'ROOM_NOT_FOUND';
  end if;

  if v_previous.status <> 'finished' then
    raise exception using errcode = 'P0001', message = 'ROOM_NOT_FINISHED';
  end if;

  -- The host may have been marked offline by stale cleanup while sitting on
  -- the Game Over screen, so host status, not presence, is what counts here.
  if not exists (
    select 1
    from public.players p
    where p.room_id = p_previous_room_id
      and p.user_id = v_user_id
      and p.is_host is true
  ) then
    raise exception using errcode = '42501', message = 'HOST_REQUIRED';
  end if;

  -- Same validation, idempotency (p_request_id) and player rows as a normal room.
  v_result := public.create_room(
    p_request_id,
    p_category,
    p_max_rounds,
    p_max_players,
    p_round_duration,
    v_previous.game_mode,
    p_host_username,
    case when v_previous.game_mode = 'local'
      then coalesce(p_local_names, array[]::text[])
      else array[]::text[]
    end,
    p_avatar_id,
    case when v_previous.game_mode = 'local'
      then p_local_avatar_ids
      else null
    end
  );
  v_room_id := (v_result -> 'room' ->> 'id')::uuid;

  update public.rooms r
  set rematch_of = p_previous_room_id
  where r.id = v_room_id
    and r.rematch_of is null;

  if v_previous.game_mode = 'online' then
    insert into public.room_invites (room_id, previous_room_id, user_id, username)
    select distinct on (p.user_id) v_room_id, p_previous_room_id, p.user_id, p.username
    from public.players p
    where p.room_id = p_previous_room_id
      and p.user_id <> v_user_id
      -- A block in either direction means no invite.
      and not exists (
        select 1
        from public.user_blocks b
        where (b.blocker_id = v_user_id and b.blocked_id = p.user_id)
           or (b.blocker_id = p.user_id and b.blocked_id = v_user_id)
      )
    order by p.user_id, p.created_at desc
    on conflict (room_id, user_id) do nothing;
  end if;

  return v_result;
end;
$function$;
