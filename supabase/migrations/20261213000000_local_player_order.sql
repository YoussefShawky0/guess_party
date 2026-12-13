-- Shared-device players were all inserted by create_room in one statement,
-- so they got the same created_at (now() is the transaction time) and every
-- "order by created_at" read returned them in random id order: the role
-- reveal could start with the last name typed. Stagger the local rows by one
-- millisecond each so they follow the host in the order they were entered.
-- Same signature, so security definer settings and grants are kept.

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
