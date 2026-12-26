-- 016 Join limits, repeated sends and stopping a Shared-Device vote.
--
--  1. Wrong room codes are limited. join_room and find_joinable_room count a
--     caller's ROOM_NOT_FOUND answers in private.code_attempts: 10 per fixed
--     10-minute window (server time), then SQLSTATE 'PT429'
--     TOO_MANY_ATTEMPTS, which PostgREST sends as HTTP 429. A raise would roll
--     the count back, so a miss is returned instead of raised: the same body
--     and HTTP status PostgREST gives a raised P0002 today (500), so every
--     app version still sees the same PostgrestException. Hits neither count
--     nor reset. The bodies moved unchanged into private cores; invite
--     accepts call the join core directly and are never counted or limited.
--     find_joinable_room is now volatile (it writes); clients call it by POST.
--  2. The same thing sent twice. send_chat_message returns the existing
--     message for the same player, round, text and target within 3 s, and
--     refuses text with nothing visible (INVALID_CHAT_CONTENT). create_cup
--     returns the creator's cup of the same name made within 10 s.
--  3. finish_game in a Shared-Device room stopped during voting: all votes in
--     -> the round is finalized as usual; otherwise the imposter gets the 20
--     points (owner rule) and the round stays unfinalized. Online unchanged.
--  4. get_my_stats counts a game only when the caller played a finalized round
--     in it.
--  5. get_vote_state adds voter_ids (who has voted, never for whom) for Online
--     rounds; [] for Shared-Device rounds.
--
-- Lock order (unchanged, one new first step): code_attempts row -> room
-- advisory lock -> rooms -> rounds -> players -> others. Only the two public
-- join RPCs and delete_current_account take the code_attempts row, and all
-- three take it first.
--
-- Idempotent.

-- ---------------------------------------------------------------------------
-- 1. Wrong room codes
-- ---------------------------------------------------------------------------

create table if not exists private.code_attempts (
  user_id uuid primary key references auth.users(id) on delete cascade,
  window_started_at timestamptz not null default now(),
  misses integer not null default 0 check (misses >= 0)
);

alter table private.code_attempts enable row level security;
revoke all privileges on table private.code_attempts from public, anon, authenticated, service_role;

-- Locks the caller's row, creating it on first use, so parallel calls of one
-- user queue here before any room lock. Refuses at the limit.
create or replace function private.claim_code_attempt(p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row private.code_attempts%rowtype;
begin
  begin
    insert into private.code_attempts (user_id, window_started_at, misses)
    values (p_user_id, now(), 0)
    on conflict (user_id) do nothing;
  exception when foreign_key_violation then
    -- The account was deleted while its token is still valid.
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end;

  select a.* into v_row
  from private.code_attempts a
  where a.user_id = p_user_id
  for update;

  if not found then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  if v_row.misses >= 10
     and v_row.window_started_at > now() - interval '10 minutes' then
    raise exception using errcode = 'PT429', message = 'TOO_MANY_ATTEMPTS';
  end if;
end;
$$;

-- Counts one miss (a window older than 10 minutes starts again) and returns
-- the body PostgREST would send for the raised P0002, with its status.
create or replace function private.code_miss(p_user_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  update private.code_attempts a
  set misses = case
        when a.window_started_at <= now() - interval '10 minutes' then 1
        else a.misses + 1
      end,
      window_started_at = case
        when a.window_started_at <= now() - interval '10 minutes' then now()
        else a.window_started_at
      end
  where a.user_id = p_user_id;

  perform pg_catalog.set_config('response.status', '500', true);
  return jsonb_build_object(
    'code', 'P0002',
    'message', 'ROOM_NOT_FOUND',
    'details', null,
    'hint', null
  );
end;
$$;

-- Body of public.join_room from 20261126000000_player_avatars.sql, unchanged.
create or replace function private.join_room_core(
  p_room_code text,
  p_username text,
  p_avatar_id text
) returns jsonb
    language plpgsql security definer
    set search_path to ''
    as $$
declare
  v_user_id uuid := (select auth.uid());
  v_username text := btrim(p_username);
  v_avatar_id text :=
    case when p_avatar_id ~ '^a[0-9]{2}$' then p_avatar_id else null end;
  v_room public.rooms%rowtype;
  v_player public.players%rowtype;
  v_online_count integer;
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  if char_length(v_username) < 2 or char_length(v_username) > 20 then
    raise exception using errcode = '22023', message = 'INVALID_USERNAME';
  end if;

  select r.* into v_room
  from public.rooms r
  where r.room_code = btrim(p_room_code)
    and r.game_mode = 'online';

  if not found then
    raise exception using errcode = 'P0002', message = 'ROOM_NOT_FOUND';
  end if;

  perform private.lock_room(v_room.id);

  select r.* into v_room
  from public.rooms r
  where r.id = v_room.id;

  if v_room.status <> 'waiting' then
    raise exception using errcode = 'P0001', message = 'ROOM_ALREADY_STARTED';
  end if;

  select p.* into v_player
  from public.players p
  where p.room_id = v_room.id
    and p.user_id = v_user_id;

  if exists (
    select 1
    from public.players p
    where p.room_id = v_room.id
      and lower(p.username) = lower(v_username)
      and (v_player.id is null or p.id <> v_player.id)
  ) then
    raise exception using errcode = '23505', message = 'USERNAME_TAKEN';
  end if;

  select count(*) into v_online_count
  from public.players p
  where p.room_id = v_room.id
    and p.is_online is true
    and (v_player.id is null or p.id <> v_player.id);

  if v_online_count >= v_room.max_players then
    raise exception using errcode = 'P0001', message = 'ROOM_FULL';
  end if;

  if v_player.id is null then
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
      v_username,
      0,
      false,
      true,
      now(),
      v_avatar_id
    )
    returning * into v_player;
  else
    update public.players p
    set username = v_username,
        is_online = true,
        last_seen_at = now(),
        avatar_id = coalesce(v_avatar_id, p.avatar_id)
    where p.id = v_player.id
    returning * into v_player;
  end if;

  return jsonb_build_object(
    'room', to_jsonb(v_room),
    'player', to_jsonb(v_player)
  );
end;
$$;

-- Body of public.find_joinable_room from 20260712000100_production_schema.sql,
-- unchanged.
CREATE OR REPLACE FUNCTION private.find_joinable_room_core(p_room_code text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_user_id uuid := (select auth.uid());
  v_room public.rooms%rowtype;
  v_online_count integer;
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  select r.* into v_room
  from public.rooms r
  where r.room_code = btrim(p_room_code)
    and r.game_mode = 'online';

  if not found then
    raise exception using errcode = 'P0002', message = 'ROOM_NOT_FOUND';
  end if;

  select count(*) into v_online_count
  from public.players p
  where p.room_id = v_room.id
    and p.is_online is true;

  if v_room.status <> 'waiting' then
    raise exception using errcode = 'P0001', message = 'ROOM_ALREADY_STARTED';
  end if;

  if v_online_count >= v_room.max_players then
    raise exception using errcode = 'P0001', message = 'ROOM_FULL';
  end if;

  return jsonb_build_object(
    'room', to_jsonb(v_room),
    'online_count', v_online_count,
    'available_slots', v_room.max_players - v_online_count
  );
end;
$$;

-- Latest definition is 20261126000000_player_avatars.sql (now the core).
-- Same signature, defaults and success result.
create or replace function public.join_room(
  p_room_code text,
  p_username text,
  p_avatar_id text default null
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  perform private.claim_code_attempt(v_user_id);

  begin
    return private.join_room_core(p_room_code, p_username, p_avatar_id);
  exception when no_data_found then
    if sqlerrm <> 'ROOM_NOT_FOUND' then
      raise;
    end if;
  end;

  return private.code_miss(v_user_id);
end;
$$;

-- Only definition: 20260712000100_production_schema.sql (now the core).
-- Volatile because a miss is written; PostgREST runs STABLE functions read-only.
create or replace function public.find_joinable_room(p_room_code text)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  perform private.claim_code_attempt(v_user_id);

  begin
    return private.find_joinable_room_core(p_room_code);
  exception when no_data_found then
    if sqlerrm <> 'ROOM_NOT_FOUND' then
      raise;
    end if;
  end;

  return private.code_miss(v_user_id);
end;
$$;

-- Latest definition is 20261126000000_player_avatars.sql. Only the join call
-- changed: an invite is never a guess, so it skips the attempt limit.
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
  v_room_code text;
  v_avatar_id text;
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

  select r.room_code into v_room_code
  from public.rooms r
  where r.id = p_room_id;

  select p.avatar_id into v_avatar_id
  from public.players p
  where p.room_id = v_invite.previous_room_id
    and p.user_id = v_user_id
  order by p.created_at desc
  limit 1;

  -- join_room enforces waiting status, capacity and unique usernames; if it
  -- raises, the invite stays as it was.
  v_result := private.join_room_core(v_room_code, v_invite.username, v_avatar_id);

  update public.room_invites i
  set status = 'accepted', responded_at = now()
  where i.room_id = p_room_id and i.user_id = v_user_id;

  return v_result;
end;
$function$;

-- Latest definition is 20261222000000_friends.sql. Only the join call changed
-- (private core: not counted, not limited).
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

  -- Capacity, status and username rules stay in the join core. It re-enters
  -- the room lock this call already holds.
  v_result := private.join_room_core(v_room.room_code, v_name, v_avatar_id);

  update public.friend_room_invites i
  set status = 'accepted', responded_at = now()
  where i.id = v_invite.id;

  return jsonb_build_object(
    'room_id', v_room.id,
    'username', v_result -> 'player' ->> 'username'
  );
end;
$$;

-- Latest definition is 20261231000000_account_deletion_lock_order.sql. The
-- auth.users delete cascades to code_attempts, so that row is taken first, as
-- the join RPCs do; it is created if missing, so a first join in flight is
-- waited for instead of overtaken. search_path is now '' (every name was
-- already qualified).
create or replace function public.delete_current_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  begin
    insert into private.code_attempts (user_id)
    values (v_user_id)
    on conflict (user_id) do nothing;
  exception when foreign_key_violation then
    -- Already deleted: nothing left to remove.
    return;
  end;

  perform 1
  from private.code_attempts a
  where a.user_id = v_user_id
  for update;

  perform private.lock_user_rooms(v_user_id);

  perform 1
  from public.rounds rd
  where rd.room_id in (
    select p.room_id
    from public.players p
    join public.rooms r on r.id = p.room_id
    where p.user_id = v_user_id
      and r.status is distinct from 'finished'
  )
  order by rd.id
  for update;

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

revoke all on function private.claim_code_attempt(uuid) from public, anon, authenticated, service_role;
revoke all on function private.code_miss(uuid) from public, anon, authenticated, service_role;
revoke all on function private.join_room_core(text, text, text) from public, anon, authenticated, service_role;
revoke all on function private.find_joinable_room_core(text) from public, anon, authenticated, service_role;
grant execute on function private.claim_code_attempt(uuid) to postgres;
grant execute on function private.code_miss(uuid) to postgres;
grant execute on function private.join_room_core(text, text, text) to postgres;
grant execute on function private.find_joinable_room_core(text) to postgres;

-- Unchanged ACLs (CREATE OR REPLACE keeps them), restated.
revoke all on function public.join_room(text, text, text) from public, anon, authenticated, service_role;
grant execute on function public.join_room(text, text, text) to authenticated, postgres, service_role;
revoke all on function public.find_joinable_room(text) from public, anon, authenticated, service_role;
grant execute on function public.find_joinable_room(text) to authenticated, postgres, service_role;

-- ---------------------------------------------------------------------------
-- 2. The same thing sent twice
-- ---------------------------------------------------------------------------

-- Spaces, format characters (zero-width, bidi marks, tags), combining marks,
-- variation selectors and blank fillers. Text made only of these shows
-- nothing. Removed only to test; the stored text keeps them.
create or replace function private.has_visible_text(p_text text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select pg_catalog.regexp_replace(
    coalesce(p_text, ''),
    '[\u0009-\u000d \u0085\u00a0\u00ad\u034f\u061c\u115f\u1160\u1680\u17b4\u17b5\u180e\u2000-\u200f\u2028-\u202f\u205f-\u206f\u2800\u3000\u3164\ufeff\uffa0\ufff9-\ufffb\u0600-\u0605\u06dd\u070f\u0890\u0891\u0300-\u036f\u0483-\u0489\u0591-\u05bd\u05bf\u05c1\u05c2\u05c4\u05c5\u05c7\u0610-\u061a\u064b-\u065f\u0670\u06d6-\u06dc\u06df-\u06e4\u06e7\u06e8\u06ea-\u06ed\u0711\u0730-\u074a\u0898-\u089f\u08ca-\u08ff\u1ab0-\u1aff\u1dc0-\u1dff\u20d0-\u20ff\ufe00-\ufe0f\ufe20-\ufe2f\U000110bd\U000110cd\U00013430-\U0001343f\U0001bca0-\U0001bca3\U0001d173-\U0001d17a\U000e0001\U000e0020-\U000e007f\U000e0100-\U000e01ef]',
    '',
    'g'
  ) <> '';
$$;

revoke all on function private.has_visible_text(text) from public, anon, authenticated, service_role;
grant execute on function private.has_visible_text(text) to postgres;

-- Latest definition is 20261228000000_chat_questions.sql. Adds the visible
-- text check and the repeat answer; everything else is unchanged.
create or replace function public.send_chat_message(
  p_room_id uuid,
  p_round_id uuid,
  p_content text,
  p_asked_player_id uuid default null,
  p_reply_to_id uuid default null
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_uid uuid := auth.uid();
  v_content text := btrim(coalesce(p_content, ''));
  v_player_id uuid;
  v_username text;
  v_message_id uuid;
  v_created_at timestamp with time zone;
  v_phase text;
begin
  if v_uid is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  if char_length(v_content) < 1 or char_length(v_content) > 500
     or not private.has_visible_text(v_content) then
    raise exception using errcode = '22023', message = 'INVALID_CHAT_CONTENT';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(v_uid::text, 0)
  );

  select p.id, p.username
    into v_player_id, v_username
  from public.players p
  where p.room_id = p_room_id
    and p.user_id = v_uid
    and p.is_online = true;

  if v_player_id is null then
    raise exception using errcode = '42501', message = 'ROOM_PARTICIPANT_REQUIRED';
  end if;

  if not exists (
    select 1
    from public.rounds r
    join public.round_participants rp on rp.round_id = r.id
    where r.id = p_round_id
      and r.room_id = p_room_id
      and rp.player_id = v_player_id
  ) then
    raise exception using errcode = '42501', message = 'ROUND_PARTICIPANT_REQUIRED';
  end if;

  -- A resend (retry, double tap) is the message already sent. The sender's
  -- advisory lock above serialises this check, and it comes before the rate
  -- limits so a resend never counts against them.
  select m.id, m.created_at
    into v_message_id, v_created_at
  from public.messages m
  where m.player_id = v_player_id
    and m.round_id = p_round_id
    and m.content = v_content
    and m.asked_player_id is not distinct from p_asked_player_id
    and m.reply_to_id is not distinct from p_reply_to_id
    and m.created_at >= now() - interval '3 seconds'
  order by m.created_at desc, m.id desc
  limit 1;

  if v_message_id is null then
    if (
      select count(*)
      from public.messages m
      where m.player_id = v_player_id
        and m.created_at >= now() - interval '10 seconds'
    ) >= 5 then
      raise exception using errcode = 'P0001', message = 'CHAT_RATE_LIMITED';
    end if;

    if p_asked_player_id is not null or p_reply_to_id is not null then
      if p_asked_player_id is not null and p_reply_to_id is not null then
        raise exception using errcode = '42501', message = 'INVALID_CHAT_TARGET';
      end if;

      -- Only the phase is read from the round.
      select r.phase
        into v_phase
      from public.rounds r
      where r.id = p_round_id;

      if v_phase is distinct from 'hints' then
        raise exception using errcode = '42501', message = 'INVALID_CHAT_TARGET';
      end if;

      if p_asked_player_id is not null then
        if p_asked_player_id = v_player_id
           or not exists (
             select 1
             from public.round_participants rp
             where rp.round_id = p_round_id
               and rp.player_id = p_asked_player_id
           ) then
          raise exception using errcode = '42501', message = 'INVALID_CHAT_TARGET';
        end if;

        -- The sender's advisory lock above serialises this check.
        if exists (
          select 1
          from public.messages m
          where m.asked_player_id = p_asked_player_id
            and m.player_id = v_player_id
            and m.created_at >= now() - interval '10 seconds'
        ) then
          raise exception using errcode = 'P0001', message = 'CHAT_RATE_LIMITED';
        end if;
      elsif not exists (
        select 1
        from public.messages m
        where m.id = p_reply_to_id
          and m.room_id = p_room_id
          and m.round_id = p_round_id
          and m.asked_player_id = v_player_id
      ) then
        raise exception using errcode = '42501', message = 'INVALID_CHAT_TARGET';
      end if;
    end if;

    insert into public.messages (room_id, round_id, player_id, content, asked_player_id, reply_to_id)
    values (p_room_id, p_round_id, v_player_id, v_content, p_asked_player_id, p_reply_to_id)
    returning id, created_at into v_message_id, v_created_at;
  end if;

  return jsonb_build_object(
    'id', v_message_id,
    'room_id', p_room_id,
    'round_id', p_round_id,
    'player_id', v_player_id,
    'username', v_username,
    'content', v_content,
    'created_at', v_created_at,
    'asked_player_id', p_asked_player_id,
    'reply_to_id', p_reply_to_id
  );
end;
$function$;

revoke execute on function public.send_chat_message(uuid, uuid, text, uuid, uuid) from public, anon;
grant execute on function public.send_chat_message(uuid, uuid, text, uuid, uuid) to authenticated, postgres, service_role;

-- Latest definition is 20261225000000_group_cup.sql. A repeat create within
-- 10 s returns the cup it made, before the five-cup limit.
create or replace function public.create_cup(p_name text)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_me uuid := (select auth.uid());
  -- Trim spaces and reject control characters anywhere, including the ends.
  v_name text := pg_catalog.btrim(p_name);
  v_now timestamptz;
  v_id uuid;
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;
  if v_name is null or pg_catalog.char_length(v_name) not between 2 and 24
     or v_name ~ '[[:cntrl:]]' then
    raise exception using errcode = 'P0001', message = 'INVALID_CUP_NAME';
  end if;

  perform private.lock_cup_account(v_me);
  v_now := pg_catalog.clock_timestamp();

  -- The account lock above serialises this check.
  select c.id into v_id
  from public.cups c
  where c.created_by = v_me
    and c.name = v_name
    and c.created_at >= v_now - interval '10 seconds'
    and exists (
      select 1 from public.cup_members m
      where m.cup_id = c.id and m.user_id = v_me and m.left_at is null
    )
  order by c.created_at desc, c.id
  limit 1;
  if v_id is not null then
    return pg_catalog.jsonb_build_object('id', v_id);
  end if;

  if (
    select pg_catalog.count(*) from public.cup_members m
    join public.cups c on c.id = m.cup_id
    where m.user_id = v_me and m.left_at is null and c.ends_at > v_now
  ) >= 5 then
    raise exception using errcode = 'P0001', message = 'CUP_LIMIT_REACHED';
  end if;

  loop
    insert into public.cups (name, code, created_by, created_at, ends_at)
    values (v_name, private.random_friend_code(), v_me, v_now, v_now + interval '336 hours')
    on conflict (code) do nothing
    returning id into v_id;
    exit when found;
  end loop;

  insert into public.cup_members (cup_id, user_id, joined_at) values (v_id, v_me, v_now);
  return pg_catalog.jsonb_build_object('id', v_id);
end;
$$;

-- ---------------------------------------------------------------------------
-- 3. Stopping a Shared-Device game during voting
-- ---------------------------------------------------------------------------

-- Only definition: 20260712000100_production_schema.sql. Online is unchanged:
-- the app cannot stop an Online game mid-vote, and Online scores feed cups and
-- wins. In a Shared-Device room the first finish settles a round left in
-- voting: with every vote in it is finalized as usual; otherwise the imposter
-- gets the 20 points (owner rule) and the round stays unfinalized, so stats
-- and finalize_voting never count it. Lock order: room, round, players.
CREATE OR REPLACE FUNCTION public.finish_game(p_room_id uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_user_id uuid := (select auth.uid());
  v_status text;
  v_mode text;
  v_round public.rounds%rowtype;
  v_required_count integer;
  v_submitted_count integer;
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  perform private.lock_room(p_room_id);

  select r.status, r.game_mode into v_status, v_mode
  from public.rooms r
  where r.id = p_room_id;

  if not found then
    raise exception using errcode = 'P0002', message = 'ROOM_NOT_FOUND';
  end if;

  if not private.is_current_host(p_room_id, v_user_id) then
    raise exception using errcode = '42501', message = 'HOST_REQUIRED';
  end if;

  if v_status = 'finished' then
    return;
  end if;

  if v_mode = 'local' then
    select rd.* into v_round
    from public.rounds rd
    where rd.room_id = p_room_id
    order by rd.round_number desc
    limit 1
    for update;

    if found and v_round.phase = 'voting' and v_round.scores_finalized_at is null then
      -- Same counts as finalize_voting for a Shared-Device round.
      select count(*) into v_required_count
      from public.round_participants rp
      where rp.round_id = v_round.id;

      select count(*) into v_submitted_count
      from public.votes v
      where v.round_id = v_round.id
        and exists (
          select 1
          from public.round_participants rp
          where rp.round_id = v_round.id
            and rp.player_id = v.voter_player_id
        );

      if v_required_count > 0 and v_submitted_count >= v_required_count then
        -- Before the room is finished: finalize_voting refuses finished rooms.
        perform public.finalize_voting(v_round.id, 'all_votes');
      else
        update public.players p
        set score = coalesce(p.score, 0) + 20
        where p.id = v_round.imposter_player_id
          and p.room_id = p_room_id;
      end if;
    end if;
  end if;

  update public.rooms r
  set status = 'finished'
  where r.id = p_room_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- 4. Stats count games with a finalized round
-- ---------------------------------------------------------------------------

-- Latest definition is 20261125000000_player_stats_shared_device.sql. Only
-- my_games changed: a game counts when my player took part in at least one
-- finalized round, so a game stopped before any result is neither played
-- nor won.
create or replace function public.get_my_stats()
returns jsonb
language plpgsql
stable
security definer
set search_path to ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_result jsonb;
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  with my_games as (
    -- Every finished game, in either mode, with a finalized round I played.
    select p.id as player_id, p.room_id, coalesce(p.score, 0) as score,
           r.game_mode = 'online' as is_online
    from public.players p
    join public.rooms r on r.id = p.room_id
    where p.user_id = v_user_id
      and r.status = 'finished'
      and r.game_mode in ('online', 'local')
      and exists (
        select 1
        from public.round_participants rp
        join public.rounds rd on rd.id = rp.round_id
        where rp.player_id = p.id
          and rd.scores_finalized_at is not null
      )
  ),
  me as (
    select player_id, room_id, score from my_games where is_online
  ),
  room_top as (
    select p.room_id, max(coalesce(p.score, 0)) as top_score
    from public.players p
    where p.room_id in (select room_id from me)
    group by p.room_id
  ),
  all_my_rounds as (
    select rd.id as round_id, rd.imposter_player_id, g.player_id, g.is_online
    from my_games g
    join public.round_participants rp on rp.player_id = g.player_id
    join public.rounds rd on rd.id = rp.round_id
    where rd.scores_finalized_at is not null
  ),
  my_rounds as (
    select round_id, imposter_player_id, player_id
    from all_my_rounds where is_online
  ),
  vote_counts as (
    select v.round_id, v.voted_player_id, count(*)::integer as votes
    from public.votes v
    where v.round_id in (select round_id from my_rounds)
    group by v.round_id, v.voted_player_id
  ),
  my_imposter_rounds as (
    select
      mr.round_id,
      coalesce((
        select vc.votes from vote_counts vc
        where vc.round_id = mr.round_id
          and vc.voted_player_id = mr.imposter_player_id
      ), 0) as imposter_votes,
      coalesce((
        select max(vc.votes) from vote_counts vc
        where vc.round_id = mr.round_id
      ), 0) as top_votes
    from my_rounds mr
    where mr.imposter_player_id = mr.player_id
  ),
  imposter_outcomes as (
    select
      ir.round_id,
      ir.top_votes > 0
        and ir.imposter_votes = ir.top_votes
        and (
          select count(*) from vote_counts vc
          where vc.round_id = ir.round_id
            and vc.votes = ir.top_votes
        ) = 1 as caught
    from my_imposter_rounds ir
  )
  select jsonb_build_object(
    'games_played', (select count(*) from my_games),
    'games_won', (
      select count(*) from me m
      join room_top t on t.room_id = m.room_id
      where t.top_score > 0 and m.score = t.top_score
    ),
    'rounds_played', (select count(*) from all_my_rounds),
    'rounds_as_imposter', (select count(*) from imposter_outcomes),
    'imposter_escapes', (select count(*) from imposter_outcomes where not caught),
    'correct_votes', (
      select count(*) from public.votes v
      join my_rounds mr
        on mr.round_id = v.round_id
       and v.voter_player_id = mr.player_id
       and v.voted_player_id = mr.imposter_player_id
    )
  )
  into v_result;

  return v_result;
end;
$$;

revoke all on function public.get_my_stats() from public, anon;
grant execute on function public.get_my_stats() to authenticated;

-- ---------------------------------------------------------------------------
-- 5. Who has voted
-- ---------------------------------------------------------------------------

-- Only definition: 20260712000100_production_schema.sql. Adds voter_ids: the
-- sorted ids of the Online voters counted in submitted_count. Never targets,
-- times or vote order. Shared-Device rounds get []. Votes stay masked.
CREATE OR REPLACE FUNCTION public.get_vote_state(p_round_id uuid) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_user_id uuid := (select auth.uid());
  v_room_id uuid;
  v_mode text;
  v_phase text;
  v_caller_player_id uuid;
  v_is_local_host boolean := false;
  v_required_count integer := 0;
  v_submitted_count integer := 0;
  v_voter_ids jsonb := '[]'::jsonb;
  v_votes jsonb := '{}'::jsonb;
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  select r.room_id, rm.game_mode, r.phase
    into v_room_id, v_mode, v_phase
  from public.rounds r
  join public.rooms rm on rm.id = r.room_id
  where r.id = p_round_id;

  if not found then
    raise exception using errcode = 'P0002', message = 'ROUND_NOT_FOUND';
  end if;

  select p.id
    into v_caller_player_id
  from public.round_participants rp
  join public.players p on p.id = rp.player_id
  where rp.round_id = p_round_id
    and p.user_id = v_user_id
  order by p.created_at asc, p.id asc
  limit 1;

  if v_caller_player_id is null then
    raise exception using errcode = '42501', message = 'ROUND_PARTICIPANT_REQUIRED';
  end if;

  v_is_local_host :=
    v_mode = 'local'
    and private.is_current_host(v_room_id, v_user_id);

  if v_mode = 'online' then
    select count(*)
      into v_required_count
    from public.round_participants rp
    join public.players p on p.id = rp.player_id
    where rp.round_id = p_round_id
      and p.is_online is true;

    select count(*),
           coalesce(jsonb_agg(v.voter_player_id order by v.voter_player_id), '[]'::jsonb)
      into v_submitted_count, v_voter_ids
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
    select count(*)
      into v_required_count
    from public.round_participants rp
    where rp.round_id = p_round_id;

    select count(*)
      into v_submitted_count
    from public.votes v
    where v.round_id = p_round_id
      and exists (
        select 1
        from public.round_participants rp
        where rp.round_id = p_round_id
          and rp.player_id = v.voter_player_id
      );
  end if;

  select coalesce(
      jsonb_object_agg(
        v.voter_player_id::text,
        v.voted_player_id::text
        order by v.voter_player_id::text
      ),
      '{}'::jsonb
    )
    into v_votes
  from public.votes v
  where v.round_id = p_round_id
    and (
      v_phase = 'results'
      or v_is_local_host
      or (v_mode = 'online' and v.voter_player_id = v_caller_player_id)
    );

  return jsonb_build_object(
    'votes', v_votes,
    'submitted_count', v_submitted_count,
    'required_count', v_required_count,
    'all_required_submitted',
      (v_required_count > 0 and v_submitted_count >= v_required_count),
    'voter_ids', v_voter_ids
  );
end;
$$;

notify pgrst, 'reload schema';
