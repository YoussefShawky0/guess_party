-- Selectable illustrated player avatars.
--
-- players.avatar_id is a catalog id ('a01'..'a24') chosen in the app. It is
-- written only by the create_room / join_room SECURITY DEFINER RPCs (clients
-- keep UPDATE on is_online, last_seen_at only). Invalid ids are stored as NULL
-- rather than raising, and the app falls back to a stable default picture.
--
-- Both RPCs gain trailing parameters with defaults. Because that creates a new
-- overload, the old signatures are dropped first so old app versions calling
-- without the new arguments resolve to the single new function.

alter table public.players
  add column if not exists avatar_id text
  check (avatar_id is null or avatar_id ~ '^a[0-9]{2}$');

drop function if exists public.create_room(uuid, text, integer, integer, integer, text, text, text[]);
drop function if exists public.join_room(text, text);

create function public.create_room(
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
      avatar_id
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
      end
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

create function public.join_room(
  p_room_code text,
  p_username text,
  p_avatar_id text default null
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

-- Rematches reuse create_room / join_room, so they must carry avatars too.
-- create_rematch gains the same trailing avatar parameters (old signature
-- dropped, old callers keep working through the defaults); respond_rematch_invite
-- keeps its signature and re-joins with the avatar the player had in the
-- previous room.
drop function if exists public.create_rematch(uuid, uuid, text, integer, integer, integer, text, text[]);

create function public.create_rematch(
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
    order by p.user_id, p.created_at desc
    on conflict (room_id, user_id) do nothing;
  end if;

  return v_result;
end;
$function$;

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
  v_result := public.join_room(v_room_code, v_invite.username, v_avatar_id);

  update public.room_invites i
  set status = 'accepted', responded_at = now()
  where i.room_id = p_room_id and i.user_id = v_user_id;

  return v_result;
end;
$function$;

revoke all on function public.create_rematch(uuid, uuid, text, integer, integer, integer, text, text[], text, text[]) from public, anon;
grant execute on function public.create_rematch(uuid, uuid, text, integer, integer, integer, text, text[], text, text[]) to authenticated;

-- Same ACLs as the routines they replace (routine_execution_grants): client
-- RPCs for authenticated, plus postgres and service_role.
revoke all on function public.create_room(uuid, text, integer, integer, integer, text, text, text[], text, text[]) from public, anon, authenticated, service_role;
grant execute on function public.create_room(uuid, text, integer, integer, integer, text, text, text[], text, text[]) to authenticated, postgres, service_role;

revoke all on function public.join_room(text, text, text) from public, anon, authenticated, service_role;
grant execute on function public.join_room(text, text, text) to authenticated, postgres, service_role;
