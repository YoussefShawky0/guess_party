-- 009 Group cup (specs/009-group-cup/plan.md).
--
-- Cup RPCs are the only writers. Gameplay never calls them. Account locks
-- serialize membership limits; cup rows serialize results and settlement.
-- The room picker checks the gameplay advisory lock without locking rooms.
-- All foreign keys have supporting indexes, including the cleanup paths.

create table if not exists public.cups (
  id uuid primary key default pg_catalog.gen_random_uuid(),
  name text not null check (pg_catalog.char_length(name) between 2 and 24
    and name !~ '[[:cntrl:]]'),
  code text not null unique check (code ~ '^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{8}$'),
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null,
  ends_at timestamptz not null check (ends_at > created_at),
  settled_at timestamptz check (settled_at >= ends_at)
);

create table if not exists public.cup_members (
  id uuid primary key default pg_catalog.gen_random_uuid(),
  cup_id uuid not null references public.cups(id) on delete cascade,
  user_id uuid references auth.users(id) on delete set null,
  joined_at timestamptz not null,
  left_at timestamptz check (left_at >= joined_at),
  unique (cup_id, user_id)
);

create table if not exists public.cup_rooms (
  room_id uuid primary key references public.rooms(id) on delete cascade,
  cup_id uuid not null references public.cups(id) on delete cascade,
  chosen_at timestamptz not null
);

create table if not exists public.cup_games (
  id uuid primary key default pg_catalog.gen_random_uuid(),
  cup_id uuid not null references public.cups(id) on delete cascade,
  room_id uuid unique references public.rooms(id) on delete set null,
  played_at timestamptz not null
);

create table if not exists public.cup_results (
  cup_game_id uuid not null references public.cup_games(id) on delete cascade,
  member_id uuid not null references public.cup_members(id) on delete cascade,
  place integer not null check (place > 0),
  points integer not null check (points between 0 and 3),
  primary key (cup_game_id, member_id)
);

create index if not exists cups_created_by_idx on public.cups (created_by);
create index if not exists cup_members_user_id_idx on public.cup_members (user_id);
create index if not exists cup_rooms_cup_id_idx on public.cup_rooms (cup_id);
create index if not exists cup_games_cup_id_idx on public.cup_games (cup_id);
create index if not exists cup_results_member_id_idx on public.cup_results (member_id);

alter table public.cups enable row level security;
alter table public.cup_members enable row level security;
alter table public.cup_rooms enable row level security;
alter table public.cup_games enable row level security;
alter table public.cup_results enable row level security;

revoke all on table public.cups, public.cup_members, public.cup_rooms,
  public.cup_games, public.cup_results from public, anon, authenticated, service_role;
grant all on table public.cups, public.cup_members, public.cup_rooms,
  public.cup_games, public.cup_results to postgres;

create or replace function private.lock_cup_account(p_user_id uuid)
returns void
language sql
volatile
set search_path to ''
as $$
  -- Dedicated two-int4 namespace. Gameplay room locks use the bigint space.
  select pg_catalog.pg_advisory_xact_lock(92961225, pg_catalog.hashtext(p_user_id::text));
$$;

create or replace function private.cup_standings(p_cup_id uuid)
returns table (member_id uuid, user_id uuid, active boolean, played bigint, points bigint, place bigint)
language sql
stable
set search_path to ''
as $$
  with totals as (
    select m.id, m.user_id, m.left_at,
           pg_catalog.count(r.points) as played,
           coalesce(pg_catalog.sum(r.points) filter (where r.game_no <= 5), 0) as points
    from public.cup_members m
    left join lateral (
      select cr.points, pg_catalog.row_number() over (
               order by cr.points desc, cr.cup_game_id
             ) as game_no
      from public.cup_results cr
      where cr.member_id = m.id
    ) r on true
    where m.cup_id = p_cup_id
    group by m.id
  )
  select t.id, t.user_id, t.user_id is not null and t.left_at is null,
         t.played, t.points,
         case when t.played > 0 then pg_catalog.rank() over (
           order by (t.played > 0) desc, t.points desc
         ) end
  from totals t;
$$;

create or replace function private.record_cup_game(p_cup_id uuid, p_room_id uuid)
returns void
language plpgsql
set search_path to ''
as $$
declare
  v_lock_timeout text := pg_catalog.current_setting('lock_timeout');
begin
  -- Held by the caller during a scan, or acquired here for a single room.
  perform 1 from public.cups c
  where c.id = p_cup_id and c.settled_at is null
  for no key update;
  if not found then
    return;
  end if;

  -- FK checks can contend with account cleanup, which locks gameplay rooms
  -- before deleting the user. Bound only the insert's lock wait so a cup
  -- read rolls back promptly and can retry without settling a partial scan.
  perform pg_catalog.set_config('lock_timeout', '100ms', true);
  with room_bounds as materialized (
    select first_round.created_at as starts_at,
           (select pg_catalog.max(rd.scores_finalized_at)
            from public.rounds rd where rd.room_id = r.id) as played_at,
           c.ends_at
    from public.cup_rooms cr
    join public.cups c on c.id = cr.cup_id
    join public.rooms r on r.id = cr.room_id
    join public.rounds first_round on first_round.room_id = r.id and first_round.round_number = 1
    where cr.cup_id = p_cup_id and r.id = p_room_id
      and r.status = 'finished' and r.game_mode = 'online'
      and not exists (select 1 from public.cup_games g where g.room_id = r.id)
  ), qualifying_rounds as materialized (
    select rd.id
    from room_bounds b
    join public.rounds rd on rd.room_id = p_room_id
    where b.played_at < b.ends_at and rd.scores_finalized_at is not null
      and (
        select pg_catalog.count(*)
        from public.votes v
        join public.round_participants rp
          on rp.round_id = v.round_id and rp.player_id = v.voter_player_id
        where v.round_id = rd.id
      ) >= 3
  ), ranked as materialized (
    select m.id as member_id, coalesce(p.score, 0) as final_score,
           pg_catalog.rank() over (order by coalesce(p.score, 0) desc)::integer as place
    from room_bounds b
    join public.cup_members m on m.cup_id = p_cup_id
      and m.joined_at < b.starts_at and (m.left_at is null or m.left_at > b.starts_at)
    join public.players p on p.room_id = p_room_id and p.user_id = m.user_id
    join public.round_participants rp on rp.player_id = p.id
    join qualifying_rounds q on q.id = rp.round_id
    group by m.id, p.id
    having pg_catalog.count(*) >= 3
  ), added as (
    insert into public.cup_games (cup_id, room_id, played_at)
    select p_cup_id, p_room_id, b.played_at
    from room_bounds b
    where (select pg_catalog.count(*) from ranked) >= 3
    on conflict (room_id) do nothing
    returning id
  )
  insert into public.cup_results (cup_game_id, member_id, place, points)
  select a.id, r.member_id, r.place,
         case when r.final_score > 0 then greatest(4 - r.place, 0) else 0 end
  from added a cross join ranked r;
  perform pg_catalog.set_config('lock_timeout', v_lock_timeout, true);
exception when foreign_key_violation then
  -- A room deleted during the eligibility query can vanish before the FK
  -- check. The entire insert rolls back, and the cup remains readable.
  if exists (select 1 from public.rooms r where r.id = p_room_id) then
    raise;
  end if;
end;
$$;

create or replace function private.sync_cup(p_cup_id uuid, p_as_of timestamptz)
returns void
language plpgsql
set search_path to ''
as $$
declare
  v_ends_at timestamptz;
  v_room_id uuid;
begin
  select c.ends_at into v_ends_at from public.cups c
  where c.id = p_cup_id and c.settled_at is null
  for no key update;
  if not found then
    return;
  end if;

  for v_room_id in
    select cr.room_id
    from public.cup_rooms cr
    join public.rooms r on r.id = cr.room_id
    where cr.cup_id = p_cup_id and r.status = 'finished'
      and not exists (select 1 from public.cup_games g where g.room_id = cr.room_id)
    order by cr.room_id
  loop
    perform private.record_cup_game(p_cup_id, v_room_id);
  end loop;

  if v_ends_at <= p_as_of then
    update public.cups c set settled_at = p_as_of where c.id = p_cup_id;
  end if;
end;
$$;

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

create or replace function public.join_cup(p_code text)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_me uuid := (select auth.uid());
  -- Same normalisation and alphabet as send_friend_request_by_code.
  v_code text := pg_catalog.upper(pg_catalog.regexp_replace(coalesce(p_code, ''), '[[:space:]-]', '', 'g'));
  v_cup public.cups%rowtype;
  v_now timestamptz;
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;
  if v_code !~ '^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{8}$' then
    raise exception using errcode = 'P0001', message = 'CUP_NOT_FOUND';
  end if;

  perform private.lock_cup_account(v_me);
  select c.* into v_cup from public.cups c
  where c.code = v_code and c.ends_at > pg_catalog.clock_timestamp()
  for no key update;
  v_now := pg_catalog.clock_timestamp();
  if not found or v_cup.ends_at <= v_now then
    raise exception using errcode = 'P0001', message = 'CUP_NOT_FOUND';
  end if;

  if exists (
    select 1 from public.cup_members m
    where m.cup_id = v_cup.id and m.user_id = v_me and m.left_at is null
  ) then
    return pg_catalog.jsonb_build_object('id', v_cup.id);
  end if;

  if (
    select pg_catalog.count(*) from public.cup_members m
    join public.cups c on c.id = m.cup_id
    where m.user_id = v_me and m.left_at is null and c.ends_at > v_now
  ) >= 5 then
    raise exception using errcode = 'P0001', message = 'CUP_LIMIT_REACHED';
  end if;
  if (
    select pg_catalog.count(*) from public.cup_members m
    where m.cup_id = v_cup.id and m.user_id is not null and m.left_at is null
  ) >= 12 then
    raise exception using errcode = 'P0001', message = 'CUP_FULL';
  end if;

  -- Rejoining starts a new eligibility window but retains the result key.
  insert into public.cup_members (cup_id, user_id, joined_at)
  values (v_cup.id, v_me, v_now)
  on conflict (cup_id, user_id) do update set joined_at = excluded.joined_at, left_at = null;
  return pg_catalog.jsonb_build_object('id', v_cup.id);
end;
$$;

create or replace function public.leave_cup(p_cup_id uuid)
returns jsonb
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
  perform private.lock_cup_account(v_me);
  perform 1 from public.cups c
  where c.id = p_cup_id and exists (
    select 1 from public.cup_members m where m.cup_id = c.id and m.user_id = v_me
  )
  for no key update;
  if not found then
    raise exception using errcode = 'P0001', message = 'CUP_NOT_FOUND';
  end if;

  -- Rejoining moves joined_at, so store what was already played first.
  perform private.sync_cup(p_cup_id, pg_catalog.clock_timestamp());
  update public.cup_members m set left_at = pg_catalog.clock_timestamp()
  where m.cup_id = p_cup_id and m.user_id = v_me and m.left_at is null;
  return '{"status":"left"}'::jsonb;
end;
$$;

create or replace function public.get_my_cups()
returns jsonb
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_me uuid := (select auth.uid());
  v_now timestamptz;
  v_ids uuid[];
  v_id uuid;
  v_list jsonb;
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;
  perform private.lock_cup_account(v_me);
  v_now := pg_catalog.clock_timestamp();

  select array(
    select visible.id
    from (
      select c.id, c.ends_at <= v_now as finished,
             pg_catalog.row_number() over (
               partition by c.ends_at <= v_now order by c.ends_at desc, c.id
             ) as recency
      from public.cup_members m
      join public.cups c on c.id = m.cup_id
      where m.user_id = v_me and m.left_at is null
    ) visible
    where not visible.finished or visible.recency <= 20
    order by visible.id
  ) into v_ids;

  -- Acquire multiple cup row locks in the same order for all readers.
  foreach v_id in array v_ids loop
    perform private.sync_cup(v_id, v_now);
  end loop;

  with summaries as (
    select c.id, c.ends_at,
           pg_catalog.jsonb_build_object(
             'id', c.id, 'name', c.name,
             'ends_in_seconds', greatest(0, pg_catalog.ceil(extract(epoch from c.ends_at - v_now))::bigint),
             'members', roster.active_members, 'games', games.total,
             'place', s.place, 'champion', coalesce(c.settled_at is not null
               and games.total >= 2 and s.place = 1 and s.points > 0, false)
           ) as item
    from public.cups c
    join lateral private.cup_standings(c.id) s on s.user_id = v_me and s.active
    cross join lateral (
      select pg_catalog.count(*) as active_members from public.cup_members m
      where m.cup_id = c.id and m.user_id is not null and m.left_at is null
    ) roster
    cross join lateral (
      select pg_catalog.count(*) as total from public.cup_games g where g.cup_id = c.id
    ) games
    where c.id = any(v_ids)
  )
  select pg_catalog.jsonb_build_object(
    'running', coalesce(pg_catalog.jsonb_agg(item order by ends_at, id)
      filter (where ends_at > v_now), '[]'::jsonb),
    'finished', coalesce(pg_catalog.jsonb_agg(item order by ends_at desc, id)
      filter (where ends_at <= v_now), '[]'::jsonb)
  ) into v_list
  from summaries;
  return v_list;
end;
$$;

create or replace function public.get_cup(p_cup_id uuid)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_me uuid := (select auth.uid());
  v_now timestamptz;
  v_cup jsonb;
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;
  perform private.lock_cup_account(v_me);
  if not exists (
    select 1 from public.cup_members m
    where m.cup_id = p_cup_id and m.user_id = v_me and m.left_at is null
  ) then
    raise exception using errcode = 'P0001', message = 'CUP_NOT_FOUND';
  end if;

  v_now := pg_catalog.clock_timestamp();
  perform private.sync_cup(p_cup_id, v_now);

  select pg_catalog.jsonb_build_object(
    'id', c.id, 'name', c.name, 'code', c.code,
    'ends_in_seconds', greatest(0, pg_catalog.ceil(extract(epoch from c.ends_at - v_now))::bigint),
    'games', games.total, 'members', roster.members
  ) into v_cup
  from public.cups c
  cross join lateral (
    select pg_catalog.count(*) as total from public.cup_games g where g.cup_id = c.id
  ) games
  cross join lateral (
    select pg_catalog.jsonb_agg(pg_catalog.jsonb_build_object(
             'id', s.member_id, 'display_name', person.info -> 'display_name',
             'avatar_id', person.info -> 'avatar_id',
             'is_me', coalesce(s.user_id = v_me, false), 'active', s.active,
             'played', s.played, 'points', s.points, 'place', s.place,
             'champion', coalesce(c.settled_at is not null and games.total >= 2
               and s.place = 1 and s.points > 0, false)
           ) order by s.place nulls last, person.info ->> 'display_name', s.member_id) as members
    from private.cup_standings(c.id) s
    left join auth.users u on u.id = s.user_id
    cross join lateral (
      select case when u.id is not null then private.friend_person(u.id, u.raw_user_meta_data) end as info
    ) person
  ) roster
  where c.id = p_cup_id;
  return v_cup;
end;
$$;

create or replace function public.get_room_cup(p_room_id uuid)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_me uuid := (select auth.uid());
  v_cup public.cups%rowtype;
  v_status text;
  v_member boolean;
  v_members bigint;
  v_now timestamptz;
  v_result jsonb;
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;
  if not private.is_room_member(p_room_id, v_me) then
    raise exception using errcode = 'P0001', message = 'CUP_NOT_FOUND';
  end if;

  perform private.lock_cup_account(v_me);
  select c.* into v_cup
  from public.cup_rooms cr join public.cups c on c.id = cr.cup_id
  where cr.room_id = p_room_id;
  if not found then
    return '{"cup":null,"is_member":false,"members_in_room":0,"result":null}'::jsonb;
  end if;

  select r.status into v_status from public.rooms r where r.id = p_room_id;
  select pg_catalog.count(*), coalesce(pg_catalog.bool_or(m.user_id = v_me), false)
  into v_members, v_member
  from public.cup_members m
  join public.players p on p.room_id = p_room_id and p.user_id = m.user_id
  where m.cup_id = v_cup.id and m.left_at is null;

  -- Use the read's start time. A successful picker selected a running cup
  -- during this same statement, so its response cannot trigger a sync.
  if v_member then
    v_now := pg_catalog.statement_timestamp();
    if v_cup.ends_at <= v_now then
      perform private.sync_cup(v_cup.id, v_now);
    elsif v_status = 'finished' then
      perform private.record_cup_game(v_cup.id, p_room_id);
    end if;
  end if;

  if v_status = 'finished' then
    if v_member then
      select pg_catalog.jsonb_build_object(
        'counted', true, 'points', r.points, 'game_place', r.place,
        'total', s.points, 'place', s.place
      ) into v_result
      from public.cup_games g
      join public.cup_results r on r.cup_game_id = g.id
      join lateral private.cup_standings(g.cup_id) s on s.member_id = r.member_id
      where g.room_id = p_room_id and g.cup_id = v_cup.id and s.user_id = v_me and s.active;
    end if;
    v_result := coalesce(v_result, '{"counted":false}'::jsonb);
  end if;

  return pg_catalog.jsonb_build_object(
    'cup', pg_catalog.jsonb_build_object('id', v_cup.id, 'name', v_cup.name),
    'is_member', v_member, 'members_in_room', v_members, 'result', v_result
  );
end;
$$;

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
  -- Try only after waiting on cup locks, so gameplay never waits for a sync.
  if not pg_catalog.pg_try_advisory_xact_lock(pg_catalog.hashtextextended(p_room_id::text, 0)) then
    raise exception using errcode = 'P0001', message = 'CUP_ROOM_LOCKED';
  end if;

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

-- Supabase default privileges can grant EXECUTE to the Data API roles.
revoke all on function private.lock_cup_account(uuid), private.cup_standings(uuid),
  private.record_cup_game(uuid, uuid), private.sync_cup(uuid, timestamptz)
  from public, anon, authenticated, service_role;
grant execute on function private.lock_cup_account(uuid), private.cup_standings(uuid),
  private.record_cup_game(uuid, uuid), private.sync_cup(uuid, timestamptz) to postgres;

revoke all on function public.create_cup(text), public.join_cup(text), public.leave_cup(uuid),
  public.get_my_cups(), public.get_cup(uuid), public.set_room_cup(uuid, uuid),
  public.get_room_cup(uuid) from public, anon, authenticated, service_role;
grant execute on function public.create_cup(text), public.join_cup(text), public.leave_cup(uuid),
  public.get_my_cups(), public.get_cup(uuid), public.set_room_cup(uuid, uuid),
  public.get_room_cup(uuid) to authenticated, postgres, service_role;
