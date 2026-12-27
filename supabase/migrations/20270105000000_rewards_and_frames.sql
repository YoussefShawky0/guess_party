create table private.player_rewards (
  user_id uuid not null references auth.users(id) on delete cascade,
  item_id text not null check (item_id in ('laurel', 'moon', 'a49')),
  earned_at timestamptz not null,
  expires_at timestamptz,
  source_week date,
  primary key (user_id, item_id),
  check (
    (item_id = 'a49' and expires_at is not null and expires_at > earned_at and source_week is not null)
    or (item_id = 'moon' and expires_at is null and source_week is not null)
    or (item_id = 'laurel' and expires_at is null and source_week is null)
  )
);

create table private.player_looks (
  user_id uuid primary key references auth.users(id) on delete cascade,
  frame_id text not null default 'plain' check (frame_id in ('plain', 'laurel', 'moon')),
  flame_equipped boolean not null default false,
  fallback_avatar_id text check (fallback_avatar_id ~ '^a(0[1-9]|[1-3][0-9]|4[0-8])$')
);

alter table private.player_rewards enable row level security;
alter table private.player_looks enable row level security;
revoke all on private.player_rewards, private.player_looks from public, anon, authenticated, service_role;

alter table public.players add column frame_id text not null default 'plain'
  check (frame_id in ('plain', 'laurel', 'moon'));
revoke insert (avatar_id, frame_id), update (avatar_id, frame_id) on public.players from public, anon, authenticated;

create function private.reward_appearance(p_user_id uuid, p_avatar_id text, p_now timestamptz)
returns table (frame_id text, avatar_id text, fallback_avatar_id text, flame_equipped boolean)
language sql
stable
set search_path to ''
as $$
  select coalesce(l.frame_id, 'plain'),
         case when flame.active then 'a49'
              when p_avatar_id = 'a49' then coalesce(l.fallback_avatar_id, 'a01')
              else coalesce(p_avatar_id, l.fallback_avatar_id) end,
         l.fallback_avatar_id,
         flame.active
  from (values (p_user_id)) u(id)
  left join private.player_looks l on l.user_id = u.id
  left join private.player_rewards r on r.user_id = u.id and r.item_id = 'a49'
  cross join lateral (
    select coalesce(l.flame_equipped and r.expires_at > p_now, false) as active
  ) flame;
$$;

create function private.resolve_player_appearance()
returns trigger
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_room record;
begin
  select status, game_mode, host_id into v_room from public.rooms where id = new.room_id;
  if tg_op = 'UPDATE' and v_room.status <> 'waiting' then
    new.avatar_id := old.avatar_id;
    new.frame_id := old.frame_id;
  elsif v_room.status = 'waiting'
        and (v_room.game_mode = 'online' or new.user_id = v_room.host_id) then
    select a.avatar_id, a.frame_id into new.avatar_id, new.frame_id
    from private.reward_appearance(new.user_id, new.avatar_id, pg_catalog.statement_timestamp()) a;
  else
    new.frame_id := 'plain';
    if new.avatar_id = 'a49' then new.avatar_id := 'a01'; end if;
  end if;
  return new;
end;
$$;

-- Existing rows predate entitlement checks. Clear legacy Flame values before freezing snapshots.
update public.players set avatar_id = 'a01' where avatar_id = 'a49';

create trigger resolve_player_appearance
before insert or update of avatar_id, frame_id on public.players
for each row execute function private.resolve_player_appearance();

create function private.laurel_game_count(p_user_id uuid)
returns integer
language sql
stable
set search_path to ''
as $$
  -- idx_players_user -> rooms_pkey. Room membership is unique per account.
  select pg_catalog.count(*)::integer
  from (
    select 1
    from public.players me
    join public.rooms r on r.id = me.room_id
    where me.user_id = p_user_id and r.game_mode = 'online' and r.status = 'finished'
      and 3 = (
        select pg_catalog.count(*) from (
          -- rounds_room_id_round_number_key, round_participants_pkey, players_pkey.
          select 1 from public.rounds rd
          where rd.room_id = r.id and rd.scores_finalized_at is not null
            and exists (
              select 1 from public.round_participants rp
              where rp.round_id = rd.id and rp.player_id = me.id
            )
            and 3 = (
              select pg_catalog.count(*) from (
                select distinct p.user_id
                from public.round_participants rp
                join public.players p on p.id = rp.player_id and p.room_id = r.id
                where rp.round_id = rd.id
                limit 3
              ) accounts
            )
          limit 3
        ) rounds
      )
    limit 30
  ) games;
$$;

create function private.my_rewards(
  p_frame_id text default null,
  p_flame_enabled boolean default null,
  p_fallback_avatar_id text default null
)
returns jsonb
language plpgsql
set search_path to ''
set timezone to 'UTC'
as $$
declare
  v_me uuid := (select auth.uid());
  v_now timestamptz;
  v_avatar text;
  v_games integer := 30;
  v_streak integer;
  v_moon jsonb;
  v_flame jsonb;
  v_flame_earned timestamptz;
  v_flame_week date;
  v_previous_expiry timestamptz;
  v_items jsonb;
  v_look record;
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;
  perform pg_catalog.pg_advisory_xact_lock(1853021, pg_catalog.hashtext(v_me::text));
  v_now := pg_catalog.clock_timestamp();

  if not exists (
    select 1 from private.player_rewards where user_id = v_me and item_id = 'laurel'
  ) then
    v_games := private.laurel_game_count(v_me);
    if v_games = 30 then
      insert into private.player_rewards (user_id, item_id, earned_at)
      values (v_me, 'laurel', v_now);
    end if;
  end if;

  -- Read only this account's persisted awards using weekly_challenge_results_pkey.
  with weeks as (
    select week_start, (pg_catalog.array_agg(earned_at order by earned_at, challenge_key))[2] as second_at
    from public.weekly_challenge_results
    where user_id = v_me and week_start <= private.weekly_challenge_week_start(v_now)
    group by week_start
    having pg_catalog.count(*) >= 2
  ), islands as (
    select *, week_start - 7 * pg_catalog.row_number() over (order by week_start)::integer as run
    from weeks
  ), numbered as (
    select *, pg_catalog.row_number() over (partition by run order by week_start) as position
    from islands
  )
  select
    (select position from numbered
     where week_start >= private.weekly_challenge_week_start(v_now) - 7
     order by week_start desc limit 1),
    (select to_jsonb(n) from numbered n where position = 4 order by week_start limit 1),
    (select to_jsonb(n) from numbered n where position % 2 = 0 order by week_start desc limit 1)
  into v_streak, v_moon, v_flame;

  if v_moon is not null then
    insert into private.player_rewards (user_id, item_id, earned_at, source_week)
    values (v_me, 'moon', (v_moon ->> 'second_at')::timestamptz, (v_moon ->> 'week_start')::date)
    on conflict (user_id, item_id) do nothing;
  end if;

  if v_flame is not null then
    v_flame_earned := (v_flame ->> 'second_at')::timestamptz;
    v_flame_week := (v_flame ->> 'week_start')::date;
    select expires_at into v_previous_expiry
    from private.player_rewards where user_id = v_me and item_id = 'a49';

    insert into private.player_rewards as r (user_id, item_id, earned_at, expires_at, source_week)
    values (v_me, 'a49', v_flame_earned, v_flame_earned + interval '15 days', v_flame_week)
    on conflict (user_id, item_id) do update
      set earned_at = excluded.earned_at, expires_at = excluded.expires_at, source_week = excluded.source_week
      where r.source_week < excluded.source_week;
    if found and v_previous_expiry <= v_flame_earned then
      update private.player_looks set flame_equipped = false
      where user_id = v_me and flame_equipped;
    end if;
  end if;

  if p_frame_id is not null then
    if p_frame_id not in ('plain', 'laurel', 'moon', 'crown', 'ice', 'flowers') then
      raise exception using errcode = 'P0001', message = 'INVALID_FRAME';
    end if;
    if p_frame_id <> 'plain' and not exists (
      select 1 from private.player_rewards where user_id = v_me and item_id = p_frame_id
    ) then
      raise exception using errcode = 'P0001', message = 'FRAME_LOCKED';
    end if;
    insert into private.player_looks (user_id, frame_id) values (v_me, p_frame_id)
    on conflict (user_id) do update set frame_id = excluded.frame_id;
  end if;

  select raw_user_meta_data ->> 'avatar_id' into v_avatar from auth.users where id = v_me;
  if v_avatar !~ '^a[0-9]{2}$' then v_avatar := null; end if;

  if p_flame_enabled is not null then
    if p_fallback_avatar_id !~ '^a(0[1-9]|[1-3][0-9]|4[0-8])$' then
      raise exception using errcode = 'P0001', message = 'INVALID_FALLBACK_AVATAR';
    end if;
    if p_flame_enabled and not exists (
      select 1 from private.player_rewards
      where user_id = v_me and item_id = 'a49' and expires_at > v_now
    ) then
      raise exception using errcode = 'P0001', message = 'FLAME_LOCKED';
    end if;
    insert into private.player_looks as l (user_id, flame_equipped, fallback_avatar_id)
    values (v_me, p_flame_enabled, coalesce(p_fallback_avatar_id, 'a01'))
    on conflict (user_id) do update set flame_equipped = excluded.flame_equipped,
      fallback_avatar_id = coalesce(p_fallback_avatar_id, l.fallback_avatar_id, excluded.fallback_avatar_id);
  end if;

  select * into v_look from private.reward_appearance(v_me, v_avatar, v_now);
  select pg_catalog.jsonb_agg(pg_catalog.jsonb_build_object(
    'id', i.id, 'owned', i.id = 'plain' or (r.earned_at is not null and (r.expires_at is null or r.expires_at > v_now)),
    'progress', case when i.id = 'a49' and r.expires_at > v_now then 2
                     when i.id = 'moon' and r.earned_at is not null then 4
                     else i.progress end,
    'target', i.target, 'earned_at', r.earned_at, 'expires_at', r.expires_at
  ) order by i.position) into v_items
  from (values
    (1, 'plain', 0, 0), (2, 'laurel', v_games, 30),
    (3, 'moon', least(coalesce(v_streak, 0), 4), 4),
    (4, 'crown', 0, 0), (5, 'ice', 0, 0), (6, 'flowers', 0, 0),
    (7, 'a49', least(coalesce(v_streak, 0), 2), 2)
  ) i(position, id, progress, target)
  left join private.player_rewards r on r.user_id = v_me and r.item_id = i.id;

  return pg_catalog.jsonb_build_object(
    'server_now', v_now, 'frame_id', v_look.frame_id, 'avatar_id', v_look.avatar_id,
    'fallback_avatar_id', v_look.fallback_avatar_id, 'flame_equipped', v_look.flame_equipped,
    'items', v_items
  );
end;
$$;

create function public.get_my_rewards()
returns jsonb
language sql
security definer
set search_path to ''
as $$
  select private.my_rewards();
$$;

create function public.set_my_frame(p_frame_id text)
returns jsonb
language sql
security definer
set search_path to ''
as $$
  select private.my_rewards(p_frame_id => coalesce(p_frame_id, ''));
$$;

create function public.set_my_flame(p_enabled boolean, p_fallback_avatar_id text default null)
returns jsonb
language sql
security definer
set search_path to ''
as $$
  select private.my_rewards(
    p_flame_enabled => coalesce(p_enabled, false),
    p_fallback_avatar_id => p_fallback_avatar_id
  );
$$;

revoke all on function private.reward_appearance(uuid, text, timestamptz),
  private.resolve_player_appearance(), private.laurel_game_count(uuid),
  private.my_rewards(text, boolean, text) from public, anon, authenticated, service_role;
revoke all on function public.get_my_rewards(), public.set_my_frame(text),
  public.set_my_flame(boolean, text) from public, anon, authenticated, service_role;
grant execute on function public.get_my_rewards(), public.set_my_frame(text),
  public.set_my_flame(boolean, text) to authenticated;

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
             'frame_id', coalesce(person.info ->> 'frame_id', 'plain'),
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

notify pgrst, 'reload schema';
