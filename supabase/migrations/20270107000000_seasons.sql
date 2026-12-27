create table private.seasons (
  id text primary key,
  starts_on date not null,
  ends_on date not null check (ends_on >= starts_on),
  exclude using gist (daterange(starts_on, ends_on, '[]') with &&)
);

create table private.season_items (
  id text primary key,
  season_id text references private.seasons(id),
  kind text not null check (kind in ('avatar', 'victory', 'legendary', 'frame', 'name_color')),
  look_id text not null,
  price integer check (price > 0),
  position integer not null,
  check (price is null or (season_id is not null and kind <> 'legendary')),
  unique (kind, look_id)
);

create table private.season_accounts (
  user_id uuid primary key references auth.users(id) on delete cascade,
  coins integer not null default 0 check (coins >= 0),
  chosen_road text references private.seasons(id),
  name_color text,
  victory_id text
);

create table private.season_openings (
  user_id uuid not null references private.season_accounts(user_id) on delete cascade,
  opened_on date not null,
  primary key (user_id, opened_on)
);

create table private.season_roads (
  user_id uuid not null references private.season_accounts(user_id) on delete cascade,
  season_id text not null references private.seasons(id),
  steps integer not null check (steps between 1 and 30),
  completed_at timestamptz,
  primary key (user_id, season_id),
  check ((steps = 30) = (completed_at is not null))
);

create table private.season_milestones (
  user_id uuid not null,
  season_id text not null,
  step integer not null,
  primary key (user_id, season_id, step),
  foreign key (user_id, season_id) references private.season_roads(user_id, season_id) on delete cascade
);

create table private.season_owned_items (
  user_id uuid not null references private.season_accounts(user_id) on delete cascade,
  item_id text not null references private.season_items(id),
  primary key (user_id, item_id)
);

-- No room or player foreign key: each receipt belongs only to its account.
create table private.season_receipts (
  user_id uuid not null references auth.users(id) on delete cascade,
  room_id uuid not null,
  finished_at timestamptz not null,
  played_on date not null,
  winner boolean not null,
  coins_paid integer,
  weekend_credit boolean not null default false,
  primary key (user_id, room_id)
);

create index season_receipts_pending on private.season_receipts (user_id, finished_at, room_id)
  where coins_paid is null;
create index season_receipts_paid_days on private.season_receipts (user_id, played_on)
  where coins_paid is not null;

alter table private.seasons enable row level security;
alter table private.season_items enable row level security;
alter table private.season_accounts enable row level security;
alter table private.season_openings enable row level security;
alter table private.season_roads enable row level security;
alter table private.season_milestones enable row level security;
alter table private.season_owned_items enable row level security;
alter table private.season_receipts enable row level security;

revoke all on private.seasons, private.season_items, private.season_accounts, private.season_openings,
  private.season_roads, private.season_milestones, private.season_owned_items, private.season_receipts
  from public, anon, authenticated, service_role;

insert into private.seasons (id, starts_on, ends_on)
values ('pharaohs', '2027-01-01', '2027-01-31');

insert into private.season_items (id, season_id, kind, look_id, price, position)
values
  ('mummy', 'pharaohs', 'avatar', 'a50', 75, 1),
  ('hippo', 'pharaohs', 'avatar', 'a51', 90, 2),
  ('croc', 'pharaohs', 'avatar', 'a52', 105, 3),
  ('pyramid', 'pharaohs', 'victory', 'pyramid', 170, 4),
  ('cat', 'pharaohs', 'legendary', 'a53', null, 5),
  ('royal', 'pharaohs', 'frame', 'royal', null, 6),
  ('gold', null, 'name_color', 'gold', null, 1);

create function private.season_now()
returns timestamptz
language sql volatile
set search_path to ''
as $$
  select pg_catalog.clock_timestamp();
$$;

create function private.record_season_receipts()
returns trigger
language plpgsql security definer
set search_path to ''
as $$
declare
  v_now timestamptz;
  v_day date;
begin
  v_now := private.season_now();
  v_day := (v_now at time zone 'Africa/Cairo')::date;
  if v_day < date '2027-01-01' then return new; end if;

  with eligible_rounds as (
    select rd.id
    from public.rounds rd
    join public.round_participants rp on rp.round_id = rd.id
    join public.players p on p.id = rp.player_id and p.room_id = new.id
    where rd.room_id = new.id and rd.scores_finalized_at is not null
    group by rd.id
    having count(distinct p.user_id) >= 3
  ), counted as (
    select rp.player_id
    from eligible_rounds rd
    join public.round_participants rp on rp.round_id = rd.id
    group by rp.player_id
    having count(*) >= 3
  ), final_scores as (
    select p.id, p.user_id, p.score, max(p.score) over () as top_score
    from public.players p
    where p.room_id = new.id
  )
  insert into private.season_receipts (user_id, room_id, finished_at, played_on, winner)
  select p.user_id, new.id, v_now, v_day, coalesce(p.score = p.top_score and p.top_score > 0, false)
  from final_scores p
  join counted c on c.player_id = p.id
  join auth.users u on u.id = p.user_id
  order by p.user_id
  on conflict (user_id, room_id) do nothing;
  return new;
exception when others then
  -- Keep gameplay available even if the receipt insert fails.
  raise warning 'Season receipt write failed (%)', sqlstate;
  return new;
end;
$$;

-- Host stop and presence finish already settle scores before this transition.
create trigger record_season_receipts
after update of status on public.rooms
for each row
when (old.status is distinct from 'finished' and new.status = 'finished' and new.game_mode = 'online')
execute function private.record_season_receipts();

create function private.owns_season_look(p_user_id uuid, p_kind text, p_look_id text)
returns boolean
language sql stable
set search_path to ''
as $$
  select exists (
    select 1 from private.season_owned_items o
    join private.season_items i on i.id = o.item_id
    where o.user_id = p_user_id and i.look_id = p_look_id
      and (i.kind = p_kind or (p_kind = 'avatar' and i.kind = 'legendary'))
  );
$$;

create function private.season_price(p_price integer, p_ends_on date, p_today date)
returns integer
language sql immutable
set search_path to ''
as $$
  select case when p_today > p_ends_on + 30 then ceil(p_price * 1.2)::integer else p_price end;
$$;

create function private.next_season_road(p_user_id uuid, p_today date)
returns text
language sql stable
set search_path to ''
as $$
  select s.id
  from private.seasons s
  join private.season_accounts a on a.user_id = p_user_id
  left join private.season_roads r on r.user_id = a.user_id and r.season_id = s.id
  where s.starts_on <= p_today and r.completed_at is null
  order by (s.id is not distinct from a.chosen_road) desc, s.starts_on desc
  limit 1;
$$;

create function private.grant_season_legendary(p_user_id uuid, p_season_id text)
returns void
language sql
set search_path to ''
as $$
  insert into private.season_owned_items (user_id, item_id)
  select p_user_id, i.id
  from private.season_items i
  join private.season_roads r on r.season_id = i.season_id
    and r.user_id = p_user_id and r.completed_at is not null
  where i.season_id = p_season_id and i.kind = 'legendary'
    and not exists (
      select 1 from private.season_items sold
      where sold.season_id = p_season_id and sold.price is not null
        and not exists (
          select 1 from private.season_owned_items o
          where o.user_id = p_user_id and o.item_id = sold.id
        )
    )
  on conflict (user_id, item_id) do nothing;
$$;

create function private.advance_season_road(p_user_id uuid, p_season_id text, p_now timestamptz)
returns table (milestone integer, coins integer)
language plpgsql
set search_path to ''
as $$
declare
  v_step integer;
begin
  insert into private.season_roads as r (user_id, season_id, steps)
  values (p_user_id, p_season_id, 1)
  on conflict (user_id, season_id) do update
    set steps = r.steps + 1, completed_at = case when r.steps = 29 then p_now end
  returning steps into v_step;

  coins := 0;
  if v_step in (7, 10, 14, 20, 21, 30) then
    insert into private.season_milestones (user_id, season_id, step)
    values (p_user_id, p_season_id, v_step)
    on conflict (user_id, season_id, step) do nothing;

    if found then
      milestone := v_step;
      coins := case when v_step in (7, 14, 21) then 12 when v_step = 30 then 150 else 0 end;
      insert into private.season_owned_items (user_id, item_id)
      select p_user_id, i.id
      from private.season_items i
      where (v_step = 10 and i.id = 'gold')
        or (v_step = 20 and i.season_id = p_season_id and i.kind = 'frame')
      on conflict (user_id, item_id) do nothing;
    end if;
  end if;

  perform private.grant_season_legendary(p_user_id, p_season_id);
  return next;
end;
$$;

create function private.settle_season(p_user_id uuid, p_now timestamptz, p_today date)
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
      select case when count(*) < 3 then (case when v_claim.winner then 5 else 3 end)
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

create function private.season_snapshot(p_user_id uuid, p_now timestamptz, p_today date, p_delta jsonb)
returns jsonb
language sql stable
set search_path to ''
as $$
  select jsonb_build_object(
    'server_now', p_now,
    'coins', a.coins,
    'road_season_id', private.next_season_road(a.user_id, p_today),
    'name_color', a.name_color,
    'victory_id', a.victory_id,
    'extras', coalesce((
      select jsonb_agg(i.id order by i.position, i.id)
      from private.season_items i
      join private.season_owned_items o on o.item_id = i.id and o.user_id = a.user_id
      where i.season_id is null
    ), '[]'::jsonb),
    'delta', p_delta,
    'seasons', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', s.id,
        'starts_at', s.starts_on::timestamp at time zone 'Africa/Cairo',
        'ends_at', (s.ends_on + 1)::timestamp at time zone 'Africa/Cairo',
        'status', case when p_today < s.starts_on then 'upcoming'
          when p_today > s.ends_on then 'past' else 'current' end,
        'steps', coalesce(r.steps, 0),
        'completed_at', r.completed_at,
        'items', coalesce((
          select jsonb_agg(jsonb_build_object(
            'id', i.id, 'kind', i.kind, 'look_id', i.look_id,
            'price', private.season_price(i.price, s.ends_on, p_today), 'owned', o.item_id is not null
          ) order by i.position, i.id)
          from private.season_items i
          left join private.season_owned_items o on o.item_id = i.id and o.user_id = a.user_id
          where i.season_id = s.id and s.starts_on <= p_today
        ), '[]'::jsonb)
      ) order by s.starts_on)
      from private.seasons s
      left join private.season_roads r on r.season_id = s.id and r.user_id = a.user_id
    ), '[]'::jsonb)
  )
  from private.season_accounts a
  where a.user_id = p_user_id;
$$;

create function private.my_season(
  p_action text, p_id text default null, p_price integer default null, p_victory_id text default null
)
returns jsonb
language plpgsql
set search_path to ''
set timezone to 'UTC'
as $$
declare
  v_me uuid := (select auth.uid());
  v_now timestamptz;
  v_today date;
  v_delta jsonb;
  v_price integer;
  v_season text;
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;
  perform pg_catalog.pg_advisory_xact_lock(1853021, pg_catalog.hashtext(v_me::text));
  v_now := private.season_now();
  v_today := (v_now at time zone 'Africa/Cairo')::date;

  -- Take the account FK lock before changing any rows that account deletion cascades to.
  perform 1 from auth.users u where u.id = v_me for key share;
  if not found then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  insert into private.season_accounts (user_id) values (v_me)
  on conflict (user_id) do nothing;
  v_delta := private.settle_season(v_me, v_now, v_today);

  if p_action = 'buy' then
    select private.season_price(i.price, s.ends_on, v_today), s.id
    into v_price, v_season
    from private.season_items i
    join private.seasons s on s.id = i.season_id
    where i.id = p_id and i.price is not null and s.starts_on <= v_today;
    if not found then
      raise exception using errcode = 'P0001', message = 'ITEM_NOT_FOUND';
    end if;
    if exists (select 1 from private.season_owned_items o where o.user_id = v_me and o.item_id = p_id) then
      raise exception using errcode = 'P0001', message = 'ITEM_OWNED';
    end if;
    if p_price is distinct from v_price then
      raise exception using errcode = 'P0001', message = 'PRICE_CHANGED';
    end if;
    update private.season_accounts a set coins = a.coins - v_price
    where a.user_id = v_me and a.coins >= v_price;
    if not found then
      raise exception using errcode = 'P0001', message = 'NOT_ENOUGH_COINS';
    end if;
    insert into private.season_owned_items (user_id, item_id) values (v_me, p_id);
    perform private.grant_season_legendary(v_me, v_season);
  elsif p_action = 'road' then
    if not exists (
      select 1 from private.seasons s
      left join private.season_roads r on r.season_id = s.id and r.user_id = v_me
      where s.id = p_id and s.starts_on <= v_today and r.completed_at is null
    ) then
      raise exception using errcode = 'P0001', message = 'ROAD_UNAVAILABLE';
    end if;
    update private.season_accounts a set chosen_road = p_id where a.user_id = v_me;
  elsif p_action = 'extras' then
    if (p_id is not null and p_id <> 'none' and not private.owns_season_look(v_me, 'name_color', p_id))
      or (p_victory_id is not null and p_victory_id <> 'none'
        and not private.owns_season_look(v_me, 'victory', p_victory_id)) then
      raise exception using errcode = 'P0001', message = 'ITEM_LOCKED';
    end if;
    update private.season_accounts a
    set name_color = case when p_id is null then a.name_color else nullif(p_id, 'none') end,
        victory_id = case when p_victory_id is null then a.victory_id else nullif(p_victory_id, 'none') end
    where a.user_id = v_me;
  end if;

  return private.season_snapshot(v_me, v_now, v_today, v_delta);
end;
$$;

create function public.sync_my_season()
returns jsonb
language sql security definer
set search_path to ''
as $$
  select private.my_season('sync');
$$;

create function public.buy_season_item(p_item_id text, p_price integer)
returns jsonb
language sql security definer
set search_path to ''
as $$
  select private.my_season('buy', p_item_id, p_price);
$$;

create function public.set_my_road(p_season_id text)
returns jsonb
language sql security definer
set search_path to ''
as $$
  select private.my_season('road', p_season_id);
$$;

create function public.set_my_extras(p_name_color text, p_victory_id text)
returns jsonb
language sql security definer
set search_path to ''
as $$
  select private.my_season('extras', p_name_color, p_victory_id => p_victory_id);
$$;

create function public.get_friend_album(p_user_id uuid)
returns jsonb
language plpgsql security definer
set search_path to ''
set timezone to 'UTC'
as $$
declare
  v_me uuid := (select auth.uid());
  v_today date := (private.season_now() at time zone 'Africa/Cairo')::date;
  v_album jsonb;
begin
  select jsonb_build_object('seasons', coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', s.id, 'completed_at', r.completed_at, 'items', coalesce((
        select jsonb_agg(jsonb_build_object(
          'id', i.id, 'kind', i.kind, 'look_id', i.look_id, 'owned', o.item_id is not null
        ) order by i.position, i.id)
        from private.season_items i
        left join private.season_owned_items o on o.item_id = i.id and o.user_id = p_user_id
        where i.season_id = s.id
      ), '[]'::jsonb)
    ) order by s.starts_on)
    from private.seasons s
    left join private.season_roads r on r.season_id = s.id and r.user_id = p_user_id
    where s.starts_on <= v_today
  ), '[]'::jsonb)) into v_album
  from public.friendships f
  where v_me is not null and p_user_id is not null
    and f.user_low = least(v_me, p_user_id) and f.user_high = greatest(v_me, p_user_id)
    and f.status = 'accepted'
    and not exists (
      select 1 from public.user_blocks b
      where (b.blocker_id = v_me and b.blocked_id = p_user_id)
         or (b.blocker_id = p_user_id and b.blocked_id = v_me)
    );
  if not found then
    raise exception using errcode = 'P0001', message = 'ALBUM_UNAVAILABLE';
  end if;
  return v_album;
end;
$$;

revoke all on function private.season_now(), private.record_season_receipts(),
  private.owns_season_look(uuid, text, text), private.season_price(integer, date, date),
  private.next_season_road(uuid, date), private.grant_season_legendary(uuid, text),
  private.advance_season_road(uuid, text, timestamptz), private.settle_season(uuid, timestamptz, date),
  private.season_snapshot(uuid, timestamptz, date, jsonb), private.my_season(text, text, integer, text)
  from public, anon, authenticated, service_role;

revoke all on function public.sync_my_season(), public.buy_season_item(text, integer),
  public.set_my_road(text), public.set_my_extras(text, text), public.get_friend_album(uuid)
  from public, anon, authenticated, service_role;
grant execute on function public.sync_my_season(), public.buy_season_item(text, integer),
  public.set_my_road(text), public.set_my_extras(text, text), public.get_friend_album(uuid)
  to authenticated;

alter table private.player_looks
  drop constraint player_looks_frame_id_check,
  add constraint player_looks_frame_id_check check (frame_id ~ '^[a-z][a-z0-9_]*$'),
  drop constraint player_looks_fallback_avatar_id_check,
  add constraint player_looks_fallback_avatar_id_check check (fallback_avatar_id ~ '^a(0[1-9]|[1-3][0-9]|4[0-8]|[5-9][0-9])$');

alter table public.players
  drop constraint players_frame_id_check,
  add constraint players_frame_id_check check (frame_id ~ '^[a-z][a-z0-9_]*$'),
  add column name_color text,
  add column victory_id text;
revoke insert (name_color, victory_id), update (name_color, victory_id) on public.players
  from public, anon, authenticated;

-- Clear legacy values even on seats whose appearance has already frozen.
alter table public.players disable trigger resolve_player_appearance;
update public.players set avatar_id = 'a01' where avatar_id ~ '^a[5-9][0-9]$';
alter table public.players enable trigger resolve_player_appearance;

-- The existing friend and cup projections already call this resolver.
create or replace function private.reward_appearance(p_user_id uuid, p_avatar_id text, p_now timestamptz)
returns table (frame_id text, avatar_id text, fallback_avatar_id text, flame_equipped boolean)
language sql
stable
set search_path to ''
as $$
  select case when l.frame_id in ('laurel', 'moon')
                or private.owns_season_look(p_user_id, 'frame', l.frame_id) then l.frame_id else 'plain' end,
         case when flame.active then 'a49'
              when p_avatar_id = 'a49'
                or (p_avatar_id ~ '^a[5-9][0-9]$' and not private.owns_season_look(p_user_id, 'avatar', p_avatar_id))
                then coalesce(fallback.avatar_id, 'a01')
              else coalesce(p_avatar_id, fallback.avatar_id) end,
         fallback.avatar_id,
         flame.active
  from (values (p_user_id)) u(id)
  left join private.player_looks l on l.user_id = u.id
  left join private.player_rewards r on r.user_id = u.id and r.item_id = 'a49'
  cross join lateral (
    select coalesce(l.flame_equipped and r.expires_at > p_now, false) as active
  ) flame
  cross join lateral (
    select case when l.fallback_avatar_id !~ '^a[5-9][0-9]$'
                  or private.owns_season_look(p_user_id, 'avatar', l.fallback_avatar_id)
                then l.fallback_avatar_id end as avatar_id
  ) fallback;
$$;

create or replace function private.resolve_player_appearance()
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
    new.name_color := old.name_color;
    new.victory_id := old.victory_id;
  elsif v_room.status = 'waiting'
        and (v_room.game_mode = 'online' or new.user_id = v_room.host_id) then
    select a.avatar_id, a.frame_id into new.avatar_id, new.frame_id
    from private.reward_appearance(new.user_id, new.avatar_id, pg_catalog.statement_timestamp()) a;
    select a.name_color, a.victory_id into new.name_color, new.victory_id
    from private.season_accounts a where a.user_id = new.user_id;
  else
    new.frame_id := 'plain';
    new.name_color := null;
    new.victory_id := null;
    if new.avatar_id = 'a49' or new.avatar_id ~ '^a[5-9][0-9]$' then new.avatar_id := 'a01'; end if;
  end if;
  return new;
end;
$$;

drop trigger resolve_player_appearance on public.players;
create trigger resolve_player_appearance
before insert or update of avatar_id, frame_id, name_color, victory_id on public.players
for each row execute function private.resolve_player_appearance();

create or replace function private.my_rewards(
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
    if p_frame_id not in ('plain', 'laurel', 'moon', 'crown', 'ice', 'flowers') and not exists (
      select 1 from private.season_items i where i.kind = 'frame' and i.look_id = p_frame_id
    ) then
      raise exception using errcode = 'P0001', message = 'INVALID_FRAME';
    end if;
    if p_frame_id <> 'plain' and not exists (
      select 1 from private.player_rewards where user_id = v_me and item_id = p_frame_id
    ) and not private.owns_season_look(v_me, 'frame', p_frame_id) then
      raise exception using errcode = 'P0001', message = 'FRAME_LOCKED';
    end if;
    insert into private.player_looks (user_id, frame_id) values (v_me, p_frame_id)
    on conflict (user_id) do update set frame_id = excluded.frame_id;
  end if;

  select raw_user_meta_data ->> 'avatar_id' into v_avatar from auth.users where id = v_me;
  if v_avatar !~ '^a[0-9]{2}$' then v_avatar := null; end if;

  if p_flame_enabled is not null then
    if p_fallback_avatar_id !~ '^a(0[1-9]|[1-3][0-9]|4[0-8])$'
      and not private.owns_season_look(v_me, 'avatar', p_fallback_avatar_id) then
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

notify pgrst, 'reload schema';
