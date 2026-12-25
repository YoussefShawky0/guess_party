-- 011 Hide the word from the imposter.
--
-- Closes two ways an imposter's client could learn the current word:
--
-- (a) public.get_round_for_player(uuid) (v1) returns rounds.character_id
--     unmasked. The app only calls get_round_for_player_v2, which redacts it,
--     so client execution of v1 is revoked.
-- (b) Round creation appended the current word to rooms.used_character_ids,
--     which every room member can read. The history now lives in the private
--     table private.room_used_characters (RLS on, no client grants). The
--     column stays for old clients but is always '[]'.
--
-- Selection is still random among the category's active words that are not
-- in the history. The history resets when FEWER THAN TWO unused words remain,
-- so elimination never pins the word; after a reset the previous round's word
-- is excluded when possible, then any active word is used as a last resort.
-- After a reset the history holds just the new word.
--
-- Both round creators call SECURITY DEFINER helpers for the history, so
-- public.create_first_round (a trigger function that is NOT security definer)
-- works whoever fires it: start_game's definer context, postgres or a direct
-- service_role update.
--
-- Idempotent.

-- Every round creator holds a lock on public.rooms from private.lock_room (or
-- its own UPDATE) until it commits, so ACCESS EXCLUSIVE waits for in-flight
-- round creation, and callers blocked behind it resume with the new function
-- bodies below. Taken first so the FK creation below cannot upgrade into a
-- deadlock with client reads.
do $$
begin
  set local lock_timeout = '15s';
  lock table public.rooms in access exclusive mode;
end
$$;

create table if not exists private.room_used_characters (
  room_id uuid not null references public.rooms(id) on delete cascade,
  character_id uuid not null references public.characters(id) on delete cascade,
  primary key (room_id, character_id)
);

-- The primary key covers room_id; deleting a character needs its own index.
create index if not exists idx_room_used_characters_character
on private.room_used_characters using btree (character_id);

alter table private.room_used_characters enable row level security;

revoke all privileges on table private.room_used_characters from public, anon, authenticated;

-- Picks the next round's word for a room. reset_history is true when fewer
-- than two unused words remain; the caller then passes it to
-- private.remember_round_character after the round row is inserted.
create or replace function private.pick_round_character(
  p_room_id uuid,
  p_category text,
  p_previous_character_id uuid,
  out picked_character_id uuid,
  out reset_history boolean
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_unused_count integer;
begin
  select count(*)
    into v_unused_count
  from public.characters c
  where c.category = p_category
    and c.is_active is true
    and not exists (
      select 1
      from private.room_used_characters u
      where u.room_id = p_room_id
        and u.character_id = c.id
    );

  reset_history := v_unused_count < 2;

  if not reset_history then
    -- At least two unused words, so excluding the previous one still leaves
    -- a choice.
    select c.id
      into picked_character_id
    from public.characters c
    where c.category = p_category
      and c.is_active is true
      and not exists (
        select 1
        from private.room_used_characters u
        where u.room_id = p_room_id
          and u.character_id = c.id
      )
      and (p_previous_character_id is null or c.id <> p_previous_character_id)
    order by random()
    limit 1;

    return;
  end if;

  select c.id
    into picked_character_id
  from public.characters c
  where c.category = p_category
    and c.is_active is true
    and (p_previous_character_id is null or c.id <> p_previous_character_id)
  order by random()
  limit 1;

  if picked_character_id is null then
    select c.id
      into picked_character_id
    from public.characters c
    where c.category = p_category
      and c.is_active is true
    order by random()
    limit 1;
  end if;
end;
$$;

-- Records a round's word. On reset the history becomes just this word.
create or replace function private.remember_round_character(
  p_room_id uuid,
  p_character_id uuid,
  p_reset_history boolean
) returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_reset_history then
    delete from private.room_used_characters u
    where u.room_id = p_room_id;
  end if;

  insert into private.room_used_characters(room_id, character_id)
  values (p_room_id, p_character_id)
  on conflict (room_id, character_id) do nothing;
end;
$$;

revoke execute on function private.pick_round_character(uuid, text, uuid) from public, anon, authenticated, service_role;
revoke execute on function private.remember_round_character(uuid, uuid, boolean) from public, anon, authenticated, service_role;
-- create_first_round runs as whoever updates the room. Client roles cannot
-- update rooms; service_role can, so it needs to reach the helpers.
grant usage on schema private to service_role;
grant execute on function private.pick_round_character(uuid, text, uuid) to postgres, service_role;
grant execute on function private.remember_round_character(uuid, uuid, boolean) to postgres, service_role;

-- Latest definitions are from 20261116000300_timestamptz_columns.sql. Only the
-- word selection and history lines change. CREATE OR REPLACE keeps ACLs.
CREATE OR REPLACE FUNCTION private.create_round_for_room(p_room_id uuid, p_round_number integer) RETURNS uuid
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_room public.rooms%rowtype;
  v_existing_round_id uuid;
  v_player_count integer;
  v_imposter_id uuid;
  v_character_id uuid;
  v_previous_character_id uuid;
  v_round_id uuid;
  v_reset_used boolean := false;
begin
  perform private.lock_room(p_room_id);

  select r.* into v_room
  from public.rooms r
  where r.id = p_room_id;

  if not found then
    raise exception using errcode = 'P0002', message = 'ROOM_NOT_FOUND';
  end if;

  select rd.id into v_existing_round_id
  from public.rounds rd
  where rd.room_id = p_room_id
    and rd.round_number = p_round_number;

  if v_existing_round_id is not null then
    return v_existing_round_id;
  end if;

  if v_room.status <> 'active' then
    raise exception using errcode = 'P0001', message = 'ROOM_NOT_ACTIVE';
  end if;

  if p_round_number <> coalesce(v_room.current_round, 0) + 1 then
    raise exception using
      errcode = 'P0001',
      message = 'UNEXPECTED_ROUND_NUMBER',
      detail = format('Expected %s, received %s.', coalesce(v_room.current_round, 0) + 1, p_round_number);
  end if;

  if p_round_number < 1 or p_round_number > v_room.max_rounds then
    raise exception using errcode = '22023', message = 'ROUND_NUMBER_OUT_OF_RANGE';
  end if;

  select count(*)
    into v_player_count
  from public.players p
  where p.room_id = p_room_id
    and (v_room.game_mode = 'local' or p.is_online is true);

  if v_player_count < 4 then
    raise exception using
      errcode = 'P0001',
      message = 'NOT_ENOUGH_PLAYERS',
      detail = 'At least 4 eligible players are required.';
  end if;

  select p.id
    into v_imposter_id
  from public.players p
  where p.room_id = p_room_id
    and (v_room.game_mode = 'local' or p.is_online is true)
  order by random()
  limit 1;

  select rd.character_id
    into v_previous_character_id
  from public.rounds rd
  where rd.room_id = p_room_id
  order by rd.round_number desc
  limit 1;

  select pick.picked_character_id, pick.reset_history
    into v_character_id, v_reset_used
  from private.pick_round_character(p_room_id, v_room.category, v_previous_character_id) pick;

  if v_character_id is null then
    raise exception using errcode = 'P0001', message = 'NO_CHARACTER_AVAILABLE';
  end if;

  insert into public.rounds(
    room_id,
    imposter_player_id,
    character_id,
    round_number,
    phase,
    phase_end_time,
    imposter_revealed
  )
  values (
    p_room_id,
    v_imposter_id,
    v_character_id,
    p_round_number,
    'hints',
    now() + make_interval(secs => v_room.round_duration),
    false
  )
  on conflict (room_id, round_number) do nothing
  returning id into v_round_id;

  if v_round_id is null then
    select rd.id into v_round_id
    from public.rounds rd
    where rd.room_id = p_room_id
      and rd.round_number = p_round_number;
    return v_round_id;
  end if;

  update public.rooms r
  set current_round = p_round_number,
      used_character_ids = '[]'::jsonb
  where r.id = p_room_id;

  perform private.remember_round_character(p_room_id, v_character_id, v_reset_used);

  return v_round_id;
end;
$$;

CREATE OR REPLACE FUNCTION public.create_first_round() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare
  v_player_count integer;
  v_imposter_id uuid;
  v_character_id uuid;
  v_previous_character_id uuid;
  v_round_id uuid;
  v_reset_used boolean := false;
begin
  if new.status = 'active'
     and coalesce(new.current_round, 0) = 0
     and old.status is distinct from 'active' then

    perform pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended(new.id::text, 0)
    );

    select count(*)
      into v_player_count
    from public.players p
    where p.room_id = new.id
      and (new.game_mode = 'local' or p.is_online is true);

    if v_player_count < 4 then
      raise exception using
        errcode = 'P0001',
        message = 'NOT_ENOUGH_PLAYERS',
        detail = 'At least 4 eligible players are required.';
    end if;

    select p.id
      into v_imposter_id
    from public.players p
    where p.room_id = new.id
      and (new.game_mode = 'local' or p.is_online is true)
    order by random()
    limit 1;

    select r.character_id
      into v_previous_character_id
    from public.rounds r
    where r.room_id = new.id
    order by r.round_number desc
    limit 1;

    select pick.picked_character_id, pick.reset_history
      into v_character_id, v_reset_used
    from private.pick_round_character(new.id, new.category, v_previous_character_id) pick;

    if v_character_id is null then
      raise exception using
        errcode = 'P0001',
        message = 'NO_CHARACTER_AVAILABLE';
    end if;

    insert into public.rounds(
      room_id,
      imposter_player_id,
      character_id,
      round_number,
      phase,
      phase_end_time,
      imposter_revealed
    )
    values (
      new.id,
      v_imposter_id,
      v_character_id,
      1,
      'hints',
      now() + make_interval(secs => new.round_duration),
      false
    )
    on conflict (room_id, round_number) do nothing
    returning id into v_round_id;

    if v_round_id is not null then
      update public.rooms r
      set current_round = 1,
          used_character_ids = '[]'::jsonb
      where r.id = new.id;

      perform private.remember_round_character(new.id, v_character_id, v_reset_used);
    end if;
  end if;

  return new;
end;
$$;

-- (a) v1 is not used by the app and returns the word unmasked.
revoke execute on function public.get_round_for_player(uuid) from public, anon, authenticated;

-- Backfill: move existing histories into the private table, skipping ids that
-- are not uuids or no longer exist (compared as text so a bad value never
-- reaches a uuid cast), then empty the column.
do $$
begin
  set local lock_timeout = '15s';
  lock table public.rooms in access exclusive mode;

  insert into private.room_used_characters(room_id, character_id)
  select distinct r.id, c.id
  from public.rooms r
  cross join lateral jsonb_array_elements_text(
    case
      when jsonb_typeof(r.used_character_ids) = 'array' then r.used_character_ids
      else '[]'::jsonb
    end
  ) used(value)
  join public.characters c on c.id::text = lower(btrim(used.value))
  on conflict (room_id, character_id) do nothing;

  update public.rooms r
  set used_character_ids = '[]'::jsonb
  where r.used_character_ids is distinct from '[]'::jsonb;
end
$$;
