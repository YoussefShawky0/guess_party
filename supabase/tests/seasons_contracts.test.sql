begin;
set local search_path = public, extensions;
select no_plan();

create or replace function private.season_now()
returns timestamptz
language sql volatile
set search_path to ''
as $$
  select current_setting('season_test.now')::timestamptz;
$$;

create function pg_temp.season_user(p_n integer) returns uuid language sql immutable as $$
  select ('a5700000-0000-4000-8000-' || lpad(p_n::text, 12, '0'))::uuid;
$$;

create function pg_temp.season_room(p_n integer) returns uuid language sql immutable as $$
  select ('a5710000-0000-4000-8000-' || lpad(p_n::text, 12, '0'))::uuid;
$$;

create function pg_temp.season_auth(p_n integer) returns text language sql as $$
  select set_config('request.jwt.claims',
    jsonb_build_object('sub', pg_temp.season_user(p_n), 'role', 'authenticated')::text, true);
$$;

create function pg_temp.season_keys(p_value jsonb) returns text[] language sql immutable as $$
  select array(select jsonb_object_keys(p_value) order by 1);
$$;

create function pg_temp.season_item(p_snapshot jsonb, p_id text) returns jsonb language sql immutable as $$
  select i from jsonb_array_elements(p_snapshot -> 'seasons') s
  cross join lateral jsonb_array_elements(s -> 'items') i
  where i ->> 'id' = p_id;
$$;

create function pg_temp.save_season(p_snapshot jsonb) returns void language plpgsql as $$
begin
  perform set_config('season_test.snapshot', p_snapshot::text, true);
end;
$$;

create function pg_temp.last_season() returns jsonb language sql stable as $$
  select current_setting('season_test.snapshot')::jsonb;
$$;

create function pg_temp.add_season_game(
  p_n integer, p_scores integer[], p_mode text default 'online',
  p_rounds integer default 3, p_accounts integer default 3, p_third_user integer default 3
) returns void language plpgsql as $$
declare
  v_room uuid := pg_temp.season_room(p_n);
  v_host uuid;
begin
  insert into public.rooms (id, host_id, category, max_rounds, max_players, round_duration,
    current_round, room_code, status, game_mode)
  values (v_room, pg_temp.season_user(1), 'animals', 3, 4, 60,
    p_rounds, (957000 + p_n)::text, 'waiting', p_mode);
  insert into public.players (room_id, user_id, username, is_host, score)
  select v_room, pg_temp.season_user(case when n = 3 then p_third_user else n end),
    'Seat ' || n, n = 1, p_scores[n]
  from generate_series(1, p_accounts) n;
  select p.id into v_host from public.players p where p.room_id = v_room and p.is_host;
  update public.rooms set status = 'active' where id = v_room;
  insert into public.rounds (room_id, character_id, imposter_player_id, round_number,
    phase, phase_end_time, imposter_revealed, scores_finalized_at)
  select v_room, (select id from public.characters limit 1), v_host, n,
    'results', now(), true, now()
  from generate_series(1, p_rounds) n
  where not exists (select 1 from public.rounds rd where rd.room_id = v_room and rd.round_number = n);
  update public.rounds set phase = 'results', imposter_revealed = true, scores_finalized_at = now()
  where room_id = v_room;
end;
$$;

insert into auth.users (id, aud, role, email, raw_user_meta_data)
select pg_temp.season_user(n), 'authenticated', 'authenticated', 'season-' || n || '@example.test',
  jsonb_build_object('display_name', 'Player ' || n, 'avatar_id', case when n = 1 then 'a53' else 'a07' end)
from generate_series(1, 5) n;

insert into private.seasons (id, starts_on, ends_on) values
  ('february', '2027-02-01', '2027-02-28'),
  ('summer', '2027-05-01', '2027-05-31');
insert into private.season_items (id, season_id, kind, look_id, price, position)
values ('future', 'february', 'avatar', 'a54', 55, 1),
  ('next_frame', 'february', 'frame', 'next_frame', null, 2);

select ok((
  select count(*) = 8 and bool_and(c.relrowsecurity)
  from pg_class c join pg_namespace n on n.oid = c.relnamespace
  where n.nspname = 'private' and c.relname in ('seasons', 'season_items', 'season_accounts',
    'season_openings', 'season_roads', 'season_milestones', 'season_owned_items', 'season_receipts')
), 'all eight Seasons tables use RLS');
select ok(not exists (
  select 1 from unnest(array['anon', 'authenticated', 'service_role']) r
  cross join pg_class c join pg_namespace n on n.oid = c.relnamespace
  where n.nspname = 'private' and (c.relname = 'seasons' or c.relname like 'season\_%') and c.relkind = 'r'
    and has_table_privilege(r, c.oid, 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER')
), 'client and service roles have no Seasons table privileges');
select ok(not exists (
  select 1 from unnest(array['anon', 'authenticated']) r
  cross join unnest(array['name_color', 'victory_id']) col
  where has_column_privilege(r, 'public.players', col, 'INSERT, UPDATE')
), 'clients cannot write frozen appearance columns');
select ok((
  select bool_and(has_function_privilege('authenticated', f, 'EXECUTE')
    and not has_function_privilege('anon', f, 'EXECUTE')
    and not has_function_privilege('service_role', f, 'EXECUTE'))
  from unnest(array['public.sync_my_season()', 'public.buy_season_item(text,integer)',
    'public.set_my_road(text)', 'public.set_my_extras(text,text)', 'public.get_friend_album(uuid)']) f
), 'only authenticated clients can call Seasons RPCs');

select set_config('season_test.now', '2026-12-31 21:59:59+00', true);
select pg_temp.add_season_game(90, array[20,0,0]);
update public.rooms set status = 'finished' where id = pg_temp.season_room(90);
select is((select count(*) from private.season_receipts where room_id = pg_temp.season_room(90)),
  0::bigint, 'a pre-launch finish earns no receipt');

set local role authenticated;
select pg_temp.season_auth(1);
select pg_temp.save_season(public.sync_my_season());
select is(pg_temp.last_season() -> 'coins', '0'::jsonb, 'pre-launch openings earn nothing');
select is(pg_temp.last_season() #> '{seasons,0,items}', '[]'::jsonb, 'upcoming items are hidden');
select throws_ok($$select public.buy_season_item('mummy', 75)$$, 'P0001', 'ITEM_NOT_FOUND', 'upcoming item cannot be bought');
select throws_ok($$select public.set_my_road('pharaohs')$$, 'P0001', 'ROAD_UNAVAILABLE', 'upcoming road cannot be chosen');

select set_config('season_test.now', '2026-12-31 22:00:00+00', true);
select pg_temp.save_season(public.sync_my_season());
select is(pg_temp.season_keys(pg_temp.last_season()),
  array['coins','delta','extras','name_color','road_season_id','seasons','server_now','victory_id'], 'exact snapshot keys');
select is(pg_temp.season_keys(pg_temp.last_season() -> 'delta'),
  array['coins','milestones','steps'], 'exact delta keys');
select is(pg_temp.season_keys(pg_temp.last_season() #> '{seasons,0}'),
  array['completed_at','ends_at','id','items','starts_at','status','steps'], 'exact season keys');
select is(pg_temp.season_keys(pg_temp.season_item(pg_temp.last_season(), 'mummy')),
  array['id','kind','look_id','owned','price'], 'exact item keys');
select is(pg_temp.last_season() #>> '{seasons,0,starts_at}', '2026-12-31T22:00:00+00:00', 'January begins at Cairo midnight');
select is(pg_temp.last_season() #>> '{seasons,0,ends_at}', '2027-01-31T22:00:00+00:00', 'January end is exclusive');
select is(pg_temp.last_season() -> 'delta', '{"coins":3,"steps":1,"milestones":[]}'::jsonb, 'launch opening earns once');
select is(public.sync_my_season() -> 'delta', '{"coins":0,"steps":0,"milestones":[]}'::jsonb, 'double sync earns nothing twice');

select is(public.get_my_rewards() ->> 'avatar_id', 'a01', 'metadata cannot equip cat');
select is(pg_temp.season_keys(public.get_my_rewards()),
  array['avatar_id','fallback_avatar_id','flame_equipped','frame_id','items','server_now'], 'old get rewards snapshot keys');
select is(jsonb_array_length(public.set_my_frame('plain') -> 'items'), 7, 'old frame call still has seven items');
select is(jsonb_array_length(public.set_my_flame(false, null) -> 'items'), 7, 'old Flame call still has seven items');
select is(public.create_room(pg_temp.season_room(91), 'animals', 3, 4, 60, 'online', 'Owner',
  array[]::text[], 'a53') #>> '{players,0,avatar_id}', 'a01', 'create cannot spoof cat');
select set_config('season_test.room_code', (select room_code from public.rooms where id = pg_temp.season_room(91)), true);
select is(public.create_room(pg_temp.season_room(92), 'animals', 3, 4, 60, 'local', 'Owner',
  array['Guest One', 'Guest Two', 'Guest Three'], 'a01', array['a53', 'a02', 'a03'])
  #>> '{players,1,avatar_id}', 'a01', 'shared seat cannot spoof cat');
select pg_temp.season_auth(2);
select is(public.join_room(current_setting('season_test.room_code'),
  'Joiner', 'a53') #>> '{player,avatar_id}', 'a01', 'join cannot spoof cat');
reset role;

select is(private.friend_person(pg_temp.season_user(1), '{"avatar_id":"a53"}') ->> 'avatar_id',
  'a01', 'friend cards also check season ownership');

select pg_temp.add_season_game(1, array[10,10,0]);
select pg_temp.add_season_game(2, array[0,0,0]);
select pg_temp.add_season_game(3, array[0,5,0]);
select pg_temp.add_season_game(4, array[7,0,0]);
select pg_temp.add_season_game(5, array[7,0,0]);
select pg_temp.add_season_game(6, array[7,0,0], 'local');
select pg_temp.add_season_game(7, array[7,0,0], 'online', 2);
select pg_temp.add_season_game(8, array[7,0,0], 'online', 3, 2);

select set_config('season_test.now', '2027-01-07 10:00:00+00', true);
set local role authenticated;
select pg_temp.season_auth(1);
select lives_ok($$select public.finish_game(pg_temp.season_room(1))$$, 'host finish writes receipts');
select lives_ok($$select public.finish_game(pg_temp.season_room(1))$$, 'double host finish is safe');
reset role;
-- Equal finish times exercise the room-id tie break for the daily price tiers.
update public.rooms set status = 'finished' where id in (pg_temp.season_room(2), pg_temp.season_room(3), pg_temp.season_room(4));
select set_config('season_test.now', '2027-01-07 22:00:00+00', true);
update public.players set is_online = false where room_id = pg_temp.season_room(5);
update public.rooms set status = 'finished' where id in (pg_temp.season_room(6), pg_temp.season_room(7), pg_temp.season_room(8));
select is((select count(*) from private.season_receipts where room_id = pg_temp.season_room(1)),
  3::bigint, 'two finishes still create one qualifying receipt per account');
select is((select count(*) from private.season_receipts where room_id = pg_temp.season_room(1) and winner),
  2::bigint, 'both tied high scorers win');
select is((select count(*) from private.season_receipts where room_id = pg_temp.season_room(2) and winner),
  0::bigint, 'all-zero scores have no winner');
select is((select played_on from private.season_receipts where room_id = pg_temp.season_room(5) limit 1),
  date '2027-01-08', 'presence finish uses the date of its Cairo midnight');
select is((select count(*) from private.season_receipts where room_id in
  (pg_temp.season_room(6), pg_temp.season_room(7), pg_temp.season_room(8))), 0::bigint,
  'Shared-Device, short and small games earn no receipt');

delete from public.rooms where id = pg_temp.season_room(4);
set local role authenticated;
select pg_temp.season_auth(3);
select lives_ok($$select public.delete_current_account()$$, 'account deletion succeeds with existing receipts');
reset role;
select is((select count(*) from private.season_receipts where user_id = pg_temp.season_user(3)),
  0::bigint, 'deletion cascades to its own receipts');
select is((select count(*) from private.season_receipts where user_id = pg_temp.season_user(1)),
  5::bigint, 'other receipts survive both room and account deletion');

select set_config('season_test.now', '2027-01-11 12:00:00+00', true);
set local role authenticated;
select pg_temp.season_auth(1);
select pg_temp.save_season(public.sync_my_season());
select is(pg_temp.last_season() -> 'delta', '{"coins":21,"steps":3,"milestones":[]}'::jsonb,
  'late sync pays 5 + 3 + 3 + 2 + 5 and the opening, with two steps for the weekend');
select is(public.sync_my_season() -> 'delta', '{"coins":0,"steps":0,"milestones":[]}'::jsonb, 'paid receipts never settle twice');
reset role;
select is((select coins_paid from private.season_receipts where user_id = pg_temp.season_user(1)
  and room_id = pg_temp.season_room(4)), 2, 'fourth game earns the smaller winner amount');
select is((select coins_paid from private.season_receipts where user_id = pg_temp.season_user(1)
  and room_id = pg_temp.season_room(5)), 5, 'next Cairo day resets the game coin tier');
select is((select count(*) from private.season_receipts where user_id = pg_temp.season_user(1)
  and weekend_credit), 2::bigint, 'Thursday to Saturday shares one weekend cap');

select set_config('season_test.now', '2027-01-12 12:00:00+00', true);
set local role authenticated;
select pg_temp.season_auth(1);
select throws_ok($$select public.buy_season_item('mummy', null)$$, 'P0001', 'PRICE_CHANGED', 'null quote is refused');
select throws_ok($$select public.buy_season_item('mummy', 74)$$, 'P0001', 'PRICE_CHANGED', 'stale quote is refused');
select throws_ok($$select public.buy_season_item('mummy', 75)$$, 'P0001', 'NOT_ENOUGH_COINS', 'cannot overspend');
select throws_ok($$select public.set_my_extras('gold', 'pyramid')$$, 'P0001', 'ITEM_LOCKED', 'cannot equip unowned extras');
select is(public.sync_my_season() -> 'delta', '{"coins":3,"steps":1,"milestones":[]}'::jsonb,
  'refused calls roll back the opening');
reset role;

update private.season_roads set steps = 6 where user_id = pg_temp.season_user(1) and season_id = 'pharaohs';
insert into private.season_receipts (user_id, room_id, finished_at, played_on, winner)
select pg_temp.season_user(1), pg_temp.season_room(n::integer + 100), d::timestamp at time zone 'Africa/Cairo', d, false
from unnest(array['2027-01-01','2027-01-02','2027-01-14','2027-01-15',
  '2027-01-21','2027-01-22','2027-01-28']::date[]) with ordinality as dates(d, n);
select set_config('season_test.now', '2027-01-31 21:59:59+00', true);
set local role authenticated;
select pg_temp.season_auth(1);
select pg_temp.save_season(public.sync_my_season());
select is(pg_temp.last_season() -> 'delta',
  '{"coins":48,"steps":8,"milestones":[{"season_id":"pharaohs","step":7},{"season_id":"pharaohs","step":10},{"season_id":"pharaohs","step":14}]}'::jsonb,
  'one sync grants every crossed milestone in order');
select is(pg_temp.last_season() -> 'extras', '["gold"]'::jsonb, 'gold belongs to account extras');
select is(pg_temp.last_season() #>> '{seasons,0,status}', 'current', 'January is current up to local midnight');
reset role;

select set_config('season_test.now', '2027-01-31 22:00:00+00', true);
set local role authenticated;
select pg_temp.season_auth(1);
select pg_temp.save_season(public.set_my_road('pharaohs'));
select is(pg_temp.last_season() #>> '{seasons,0,status}', 'past', 'January changes at the local month edge');
select is(pg_temp.last_season() #>> '{seasons,1,steps}', '1', 'road choice settles the opening on the former road first');
select is(pg_temp.last_season() ->> 'road_season_id', 'pharaohs', 'an unfinished past road can be chosen');
reset role;

update private.season_accounts set coins = 700 where user_id = pg_temp.season_user(1);
update private.season_roads set steps = 19 where user_id = pg_temp.season_user(1) and season_id = 'pharaohs';
select set_config('season_test.now', '2027-02-02 12:00:00+00', true);
set local role authenticated;
select pg_temp.season_auth(1);
select pg_temp.save_season(public.buy_season_item('mummy', 75));
select is(pg_temp.last_season() -> 'coins', '628'::jsonb, 'buy debits only the price and credits the opening');
select is(pg_temp.last_season() -> 'delta', '{"coins":3,"steps":1,"milestones":[{"season_id":"pharaohs","step":20}]}'::jsonb,
  'purchase delta contains earnings and the Royal milestone');
select throws_ok($$select public.buy_season_item('mummy', 75)$$, 'P0001', 'ITEM_OWNED', 'double buy is refused');
select is(public.sync_my_season() -> 'coins', '628'::jsonb, 'duplicate buy cannot debit twice');
select is(public.set_my_frame('royal') ->> 'frame_id', 'royal', 'owned Royal frame equips through the existing call');
select is(pg_temp.season_keys(public.set_my_frame('royal')),
  array['avatar_id','fallback_avatar_id','flame_equipped','frame_id','items','server_now'], 'old frame call keeps exact keys');
select is(public.set_my_flame(false, 'a50') ->> 'fallback_avatar_id', 'a50', 'owned season avatar is a valid Flame fallback');
select throws_ok($$select public.set_my_flame(false, 'a53')$$, 'P0001', 'INVALID_FALLBACK_AVATAR', 'unowned cat is not a fallback');
select is(pg_temp.season_keys(public.set_my_flame(false, null)),
  array['avatar_id','fallback_avatar_id','flame_equipped','frame_id','items','server_now'], 'old Flame call keeps exact keys');
select pg_temp.save_season(public.buy_season_item('hippo', 90));
select pg_temp.save_season(public.buy_season_item('croc', 105));
select pg_temp.save_season(public.buy_season_item('pyramid', 170));
select is(pg_temp.season_item(pg_temp.last_season(), 'cat') -> 'owned', 'false'::jsonb,
  'last purchase alone does not grant Legendary while the road is unfinished');
select is(public.set_my_extras('gold', 'pyramid') ->> 'victory_id', 'pyramid', 'owned victory equips');
select is(public.set_my_extras(null, null) ->> 'name_color', 'gold', 'null keeps an equipped extra');

select is(public.join_room(current_setting('season_test.room_code'), 'Owner', 'a50') #>> '{player,avatar_id}',
  'a50', 'an owned season avatar is allowed on waiting rejoin');
select pg_temp.season_auth(4);
select lives_ok($$select public.join_room(current_setting('season_test.room_code'), 'Fourth')$$, 'third Online member joins');
select pg_temp.season_auth(5);
select lives_ok($$select public.join_room(current_setting('season_test.room_code'), 'Fifth')$$, 'fourth Online member joins');
select pg_temp.season_auth(1);
select lives_ok($$select public.start_game(pg_temp.season_room(91))$$, 'game starts with equipped appearance');
select is(public.set_my_extras('none', 'none') ->> 'name_color', null::text, 'none clears an equipped extra');
reset role;

update public.players set name_color = null, victory_id = null, avatar_id = 'a07', frame_id = 'plain'
where room_id = pg_temp.season_room(91) and is_host;
select is((select avatar_id || '/' || frame_id || '/' || name_color || '/' || victory_id from public.players
  where room_id = pg_temp.season_room(91) and is_host),
  'a50/royal/gold/pyramid', 'active seat freezes name colour and victory with avatar and frame');

update private.season_roads set steps = 29 where user_id = pg_temp.season_user(1) and season_id = 'pharaohs';
select set_config('season_test.now', '2027-02-03 12:00:00+00', true);
set local role authenticated;
select pg_temp.season_auth(1);
select pg_temp.save_season(public.sync_my_season());
select is(pg_temp.season_item(pg_temp.last_season(), 'cat') -> 'owned', 'true'::jsonb, 'last step grants Legendary after all purchases');
select is(pg_temp.last_season() -> 'delta',
  '{"coins":153,"steps":1,"milestones":[{"season_id":"pharaohs","step":30}]}'::jsonb, 'last step grants 150 coins once');
select is(pg_temp.last_season() ->> 'road_season_id', 'february', 'completed chosen road hands off to the current road');
select throws_ok($$select public.set_my_road('pharaohs')$$, 'P0001', 'ROAD_UNAVAILABLE', 'completed road cannot be chosen');
reset role;

insert into private.season_accounts (user_id, coins) values (pg_temp.season_user(2), 700);
insert into private.season_roads (user_id, season_id, steps, completed_at)
values (pg_temp.season_user(2), 'pharaohs', 30, '2027-01-31 12:00:00+00');
select set_config('season_test.now', '2027-03-02 21:59:59+00', true);
set local role authenticated;
select pg_temp.season_auth(2);
select pg_temp.save_season(public.sync_my_season());
select is(pg_temp.season_item(pg_temp.last_season(), 'mummy') -> 'price', '75'::jsonb,
  'base price holds through Cairo ends_on plus 30');
select set_config('season_test.now', '2027-03-02 22:00:00+00', true);
select throws_ok($$select public.buy_season_item('mummy', 75)$$, 'P0001', 'PRICE_CHANGED', '30-day quote expires at Cairo midnight');
select pg_temp.save_season(public.buy_season_item('mummy', 90));
select is(pg_temp.season_item(pg_temp.last_season(), 'mummy') -> 'price', '90'::jsonb, 'older item costs 120 percent');
select pg_temp.save_season(public.buy_season_item('hippo', 108));
select pg_temp.save_season(public.buy_season_item('croc', 126));
select is(pg_temp.season_item(pg_temp.last_season(), 'cat') -> 'owned', 'false'::jsonb, 'missing a priced item keeps Legendary locked');
select pg_temp.save_season(public.buy_season_item('pyramid', 204));
select is(pg_temp.season_item(pg_temp.last_season(), 'cat') -> 'owned', 'true'::jsonb, 'last purchase grants Legendary on a completed road');
reset role;
select is(private.season_price(76, date '2027-01-31', date '2027-03-03'), 92, 'price adjustment rounds up');

update private.season_roads set steps = 19 where user_id = pg_temp.season_user(2) and season_id = 'february';
select set_config('season_test.now', '2027-03-04 12:00:00+00', true);
set local role authenticated;
select pg_temp.season_auth(2);
select pg_temp.save_season(public.sync_my_season());
select is(pg_temp.season_item(pg_temp.last_season(), 'next_frame') -> 'owned', 'true'::jsonb, 'step 20 grants the frame of its own season');
select is(pg_temp.season_item(pg_temp.last_season(), 'royal') -> 'owned', 'false'::jsonb, 'another season road never grants Royal');
reset role;

insert into public.friendships (user_low, user_high, requested_by, status)
values (pg_temp.season_user(1), pg_temp.season_user(2), pg_temp.season_user(1), 'accepted');
set local role authenticated;
select pg_temp.season_auth(2);
select pg_temp.save_season(public.get_friend_album(pg_temp.season_user(1)));
select is(pg_temp.season_keys(pg_temp.last_season()), array['seasons'], 'exact album keys');
select is(pg_temp.season_keys(pg_temp.last_season() #> '{seasons,0}'),
  array['completed_at','id','items'], 'album season has no coin or road totals');
select is(pg_temp.season_keys(pg_temp.season_item(pg_temp.last_season(), 'cat')),
  array['id','kind','look_id','owned'], 'album items do not carry prices');
select is(pg_temp.season_item(pg_temp.last_season(), 'cat') -> 'owned', 'true'::jsonb, 'accepted friend sees owned item');
select is(jsonb_array_length(pg_temp.last_season() -> 'seasons'), 2, 'album includes only started seasons');
select pg_temp.season_auth(4);
select throws_ok($$select public.get_friend_album(pg_temp.season_user(1))$$, 'P0001', 'ALBUM_UNAVAILABLE', 'stranger gets uniform denial');
reset role;
select ok(not exists (select 1 from private.season_accounts where user_id = pg_temp.season_user(4)),
  'album does not initialize an account');
insert into public.user_blocks (blocker_id, blocked_id) values (pg_temp.season_user(1), pg_temp.season_user(2));
set local role authenticated;
select pg_temp.season_auth(2);
select throws_ok($$select public.get_friend_album(pg_temp.season_user(1))$$, 'P0001', 'ALBUM_UNAVAILABLE', 'incoming block denies album');
select pg_temp.season_auth(1);
select throws_ok($$select public.get_friend_album(pg_temp.season_user(2))$$, 'P0001', 'ALBUM_UNAVAILABLE', 'outgoing block denies album');
reset role;

select set_config('season_test.now', '2027-04-29 21:59:59+00', true);
set local role authenticated;
select pg_temp.season_auth(5);
select is(public.sync_my_season() #>> '{delta,coins}', '3', 'opening before the Cairo spring transition');
select set_config('season_test.now', '2027-04-29 22:00:00+00', true);
select pg_temp.save_season(public.sync_my_season());
select is(pg_temp.last_season() #>> '{delta,coins}', '3', 'the spring clock jump starts a new Cairo date');
select is(pg_temp.last_season() #>> '{seasons,2,starts_at}', '2027-04-30T21:00:00+00:00', 'May starts at the summer UTC offset');
select set_config('season_test.now', '2027-04-30 21:00:00+00', true);
select is(public.sync_my_season() #>> '{seasons,2,status}', 'current', 'summer season changes at 21:00 UTC');
reset role;

set local role authenticated;
select pg_temp.season_auth(1);
select lives_ok($$select public.start_game(pg_temp.season_room(92))$$, 'Shared-Device fixture starts');
reset role;
update public.rounds set phase = 'voting' where room_id = pg_temp.season_room(92);
set local role authenticated;
select lives_ok($$select public.finish_game(pg_temp.season_room(92))$$, 'Shared-Device stop settles a vote');
reset role;
select is((select p.score from public.rounds rd join public.players p on p.id = rd.imposter_player_id
  where rd.room_id = pg_temp.season_room(92)), 20, 'stopped-vote imposter keeps the final points');
select is((select count(*) from private.season_receipts where room_id = pg_temp.season_room(92)),
  0::bigint, 'stopped Shared-Device votes never write Online receipts');

-- The usual ending: the last vote is counted, then the host's app closes the game.
select pg_temp.add_season_game(94, array[0,0,0], p_third_user => 4);
update public.rounds set phase = 'voting', imposter_revealed = false, scores_finalized_at = null
where room_id = pg_temp.season_room(94) and round_number = 3;
insert into public.votes (round_id, voter_player_id, voted_player_id)
select rd.id, p.id, case when p.id <> rd.imposter_player_id then rd.imposter_player_id else (
  select o.id from public.players o where o.room_id = rd.room_id and o.id <> p.id order by o.id limit 1) end
from public.rounds rd join public.players p on p.room_id = rd.room_id
where rd.room_id = pg_temp.season_room(94) and rd.round_number = 3;
-- Players cannot read this row themselves, so the id is looked up first.
select set_config('season_test.round', (select id::text from public.rounds
  where room_id = pg_temp.season_room(94) and round_number = 3), true);
set local role authenticated;
select pg_temp.season_auth(1);
select lives_ok($$select public.finalize_voting(current_setting('season_test.round')::uuid, 'timer')$$, 'the last vote is counted');
select lives_ok($$select public.finish_game(pg_temp.season_room(94))$$, 'the game then ends');
reset role;
select is((select count(*) from private.season_receipts where room_id = pg_temp.season_room(94)),
  3::bigint, 'a normal ending writes one receipt per player');
select ok((select count(*) = 2 and bool_and(p.id <> rd.imposter_player_id)
  from private.season_receipts s
  join public.players p on p.room_id = s.room_id and p.user_id = s.user_id
  join public.rounds rd on rd.room_id = s.room_id and rd.round_number = 3
  where s.room_id = pg_temp.season_room(94) and s.winner), 'winners follow the last vote');

select pg_temp.add_season_game(93, array[20,10,0], p_third_user => 4);

alter table private.season_receipts add constraint test_refuse_receipt
  check (room_id <> 'a5710000-0000-4000-8000-000000000093') not valid;
set local role authenticated;
select pg_temp.season_auth(1);
select lives_ok($$select public.finish_game(pg_temp.season_room(93))$$, 'a receipt write error does not stop a game from finishing');
reset role;
select is((select status from public.rooms where id = pg_temp.season_room(93)), 'finished', 'finish survives failed insert');
select is((select count(*) from private.season_receipts where room_id = pg_temp.season_room(93)),
  0::bigint, 'a failed receipt statement writes no partial result');

select * from finish();
rollback;
