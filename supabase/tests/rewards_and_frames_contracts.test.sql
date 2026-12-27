begin;
select plan(60);

set local search_path = public, extensions;

insert into auth.users (id, aud, role, email, raw_user_meta_data)
values
  ('a5500000-0000-4000-8000-000000000001', 'authenticated', 'authenticated', 'reward-owner@example.test',
   '{"display_name":"Owner","avatar_id":"a49"}'),
  ('a5500000-0000-4000-8000-000000000002', 'authenticated', 'authenticated', 'reward-other@example.test',
   '{"display_name":"Other","avatar_id":"a07"}');

create function pg_temp.reward_room_id(p_n integer) returns uuid language sql immutable as $$
  select ('a5510000-0000-4000-8000-' || lpad(p_n::text, 12, '0'))::uuid;
$$;

create function pg_temp.add_reward_room(
  p_n integer, p_mode text, p_status text, p_rounds integer, p_accounts integer,
  p_last_finalized boolean default true, p_last_played boolean default true
) returns void language plpgsql as $$
declare
  v_room uuid := pg_temp.reward_room_id(p_n);
  v_round uuid;
  v_owner_player uuid;
begin
  insert into public.rooms (id, host_id, category, max_rounds, max_players,
    round_duration, current_round, room_code, status, game_mode)
  values (v_room, 'a5500000-0000-4000-8000-000000000001', 'animals', 3, 4, 60, p_rounds,
    (928000 + p_n)::text, 'waiting', p_mode);
  insert into public.players (room_id, user_id, username, is_host, avatar_id)
  values (v_room, 'a5500000-0000-4000-8000-000000000001', 'Owner', true, 'a49')
  returning id into v_owner_player;
  insert into public.players (room_id, user_id, username, is_host)
  select v_room, gen_random_uuid(), 'Seat ' || seat, false
  from generate_series(2, p_accounts + case when p_last_played then 0 else 1 end) seat;
  -- Seats can only be added while waiting; the look freezes after that.
  if p_status <> 'waiting' then
    update public.rooms set status = p_status where id = v_room;
  end if;
  for n in 1..p_rounds loop
    insert into public.rounds (room_id, character_id, imposter_player_id, round_number,
      phase, phase_end_time, imposter_revealed, scores_finalized_at)
    values (v_room, (select id from public.characters limit 1), v_owner_player, n,
      'results', now(), true,
      case when p_last_finalized or n < p_rounds then '2026-01-01'::timestamptz end)
    returning id into v_round;
    -- Inserting a round already records everyone who is online.
    if n = p_rounds and not p_last_played then
      delete from public.round_participants
      where round_id = v_round and player_id = v_owner_player;
    end if;
  end loop;
end;
$$;

create function pg_temp.reward_item(p_snapshot jsonb, p_id text)
returns jsonb language sql as $$
  select i from jsonb_array_elements(p_snapshot -> 'items') i where i ->> 'id' = p_id;
$$;

create function pg_temp.reward_week(p_week date, p_second_at timestamptz)
returns void language sql as $$
  insert into public.weekly_challenge_results (user_id, week_start, challenge_key, earned_at)
  values
    ('a5500000-0000-4000-8000-000000000001', p_week, 'score_points', p_second_at - interval '1 hour'),
    ('a5500000-0000-4000-8000-000000000001', p_week, 'play_rounds', p_second_at);
$$;

select ok((select bool_and(relrowsecurity) from pg_class
  where oid in ('private.player_looks'::regclass, 'private.player_rewards'::regclass)), 'private reward tables use RLS');
select ok(not exists (
  select 1
  from unnest(array['anon', 'authenticated', 'service_role']) account
  cross join unnest(array['private.player_looks', 'private.player_rewards']) relation
  where has_table_privilege(account, relation, 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER')
), 'client and service roles have no reward table grants');
select ok(not exists (
  select 1 from unnest(array['anon', 'authenticated']) account
  cross join unnest(array['avatar_id', 'frame_id']) col
  where has_column_privilege(account, 'public.players', col, 'INSERT, UPDATE')
) and has_column_privilege('authenticated', 'public.players', 'last_seen_at', 'UPDATE'), 'clients cannot write appearance and retain presence updates');
select ok((select bool_and(has_function_privilege('authenticated', rpc, 'EXECUTE')
  and not has_function_privilege('anon', rpc, 'EXECUTE')
  and not has_function_privilege('service_role', rpc, 'EXECUTE'))
  from unnest(array['public.get_my_rewards()', 'public.set_my_frame(text)',
    'public.set_my_flame(boolean,text)']) rpc), 'only authenticated clients can call reward RPCs');
select ok(not exists (select 1 from pg_publication_tables where schemaname = 'private'
  and tablename in ('player_rewards', 'player_looks')), 'private rewards and looks are outside Realtime');
set local role authenticated;
select set_config('request.jwt.claims', '{}', true);
select throws_ok($$select public.get_my_rewards()$$, '28000', 'AUTH_REQUIRED', 'reward snapshot requires an account');
reset role;

select pg_temp.add_reward_room(n, 'online', 'finished', 3, 3) from generate_series(1, 29) n;
select pg_temp.add_reward_room(30, 'online', 'finished', 2, 3);
select pg_temp.add_reward_room(31, 'online', 'finished', 3, 2);
select pg_temp.add_reward_room(32, 'online', 'finished', 3, 3, false);
select pg_temp.add_reward_room(33, 'local', 'finished', 3, 3);
select pg_temp.add_reward_room(34, 'online', 'waiting', 3, 3);
select pg_temp.add_reward_room(35, 'online', 'finished', 3, 3, true, false);
select pg_temp.add_reward_room(36, 'online', 'active', 3, 3);

select is((select avatar_id from public.players where room_id = pg_temp.reward_room_id(1) and is_host), 'a01', 'raw Flame is replaced when a seat is added');
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a5500000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select is(public.get_my_rewards() - 'server_now', $json$
{
  "frame_id":"plain","avatar_id":"a01","fallback_avatar_id":null,"flame_equipped":false,
  "items":[
    {"id":"plain","owned":true,"progress":0,"target":0,"earned_at":null,"expires_at":null},
    {"id":"laurel","owned":false,"progress":29,"target":30,"earned_at":null,"expires_at":null},
    {"id":"moon","owned":false,"progress":0,"target":4,"earned_at":null,"expires_at":null},
    {"id":"crown","owned":false,"progress":0,"target":0,"earned_at":null,"expires_at":null},
    {"id":"ice","owned":false,"progress":0,"target":0,"earned_at":null,"expires_at":null},
    {"id":"flowers","owned":false,"progress":0,"target":0,"earned_at":null,"expires_at":null},
    {"id":"a49","owned":false,"progress":0,"target":2,"earned_at":null,"expires_at":null}
  ]
}
$json$::jsonb, 'exact snapshot at 29 excludes short, small, local, unfinished and spectator games');
select ok((public.get_my_rewards() ->> 'server_now') like '%+00:00', 'snapshot reports UTC');
select throws_ok($$select public.set_my_frame('laurel')$$, 'P0001', 'FRAME_LOCKED', 'Laurel stays locked at 29');
select throws_ok($$select public.set_my_frame('moon')$$, 'P0001', 'FRAME_LOCKED', 'Moon starts locked');
select throws_ok($$select public.set_my_frame('bad')$$, 'P0001', 'INVALID_FRAME', 'unknown frame is invalid');
select throws_ok($$select public.set_my_flame(true, 'a49')$$, 'P0001', 'INVALID_FALLBACK_AVATAR', 'Flame cannot be a fallback');
select throws_ok($$select public.set_my_flame(true, 'a07')$$, 'P0001', 'FLAME_LOCKED', 'raw metadata cannot unlock Flame');
reset role;

update public.rounds set scores_finalized_at = now() where room_id = pg_temp.reward_room_id(32);
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a5500000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select is(pg_temp.reward_item(public.get_my_rewards(), 'laurel') ->> 'owned', 'true', 'the third finalized round in the 30th game awards Laurel');
select is(pg_temp.reward_item(public.get_my_rewards(), 'laurel') ->> 'progress', '30', 'Laurel progress is capped');
select is(public.set_my_frame('laurel') ->> 'frame_id', 'laurel', 'unlocked Laurel can be equipped');
select throws_ok($$select public.set_my_frame('crown')$$, 'P0001', 'FRAME_LOCKED', 'Crown stays locked');
select throws_ok($$select public.set_my_frame('ice')$$, 'P0001', 'FRAME_LOCKED', 'Ice stays locked');
select throws_ok($$select public.set_my_frame('flowers')$$, 'P0001', 'FRAME_LOCKED', 'Flowers stay locked');
reset role;

-- The earned item survives removal of qualifying history.
delete from public.rooms where id = pg_temp.reward_room_id(1);
select pg_temp.reward_week('2024-12-28', '2024-12-29 12:00+00');
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a5500000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select is(pg_temp.reward_item(public.get_my_rewards(), 'laurel') ->> 'progress', '30', 'earned Laurel does not depend on later gameplay scans');
select is(pg_temp.reward_item(public.get_my_rewards(), 'a49') ->> 'owned', 'false', 'one historical week never awards Flame');
select is(pg_temp.reward_item(public.get_my_rewards(), 'a49') ->> 'earned_at', null::text, 'one week records no Flame grant');
reset role;

select pg_temp.reward_week('2025-01-04', '2025-01-05 12:00+00');
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a5500000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select is(pg_temp.reward_item(public.get_my_rewards(), 'a49') ->> 'earned_at', '2025-01-05T12:00:00+00:00', 'two consecutive weeks cross the calendar year');
select is(pg_temp.reward_item(public.get_my_rewards(), 'a49') ->> 'expires_at', '2025-01-20T12:00:00+00:00', 'expiry is 15 days after the second challenge');
select is(pg_temp.reward_item(public.get_my_rewards(), 'a49') ->> 'owned', 'false', 'historic Flame grant stays expired');
reset role;

select set_config('reward.week', private.weekly_challenge_week_start(now())::text, true);
select pg_temp.reward_week(current_setting('reward.week')::date - 21, now() - interval '15 days');
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a5500000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select is(pg_temp.reward_item(public.get_my_rewards(), 'moon') ->> 'progress', '0', 'a gap breaks streak progress');
reset role;

select pg_temp.reward_week(current_setting('reward.week')::date - 14, now() - interval '14 days');
select pg_temp.reward_week(current_setting('reward.week')::date - 7, now() - interval '7 days');
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a5500000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select is(pg_temp.reward_item(public.get_my_rewards(), 'moon') ->> 'progress', '3', 'three consecutive weeks show three of four');
select is((pg_temp.reward_item(public.get_my_rewards(), 'a49') ->> 'earned_at')::timestamptz, now() - interval '14 days', 'week three does not renew Flame');
select is(public.get_my_rewards() ->> 'flame_equipped', 'false', 'earning never equips Flame');
select is(public.set_my_flame(true, 'a07') ->> 'avatar_id', 'a49', 'live Flame uses server equipped state');
reset role;

select pg_temp.reward_week(current_setting('reward.week')::date, now() - interval '1 minute');
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a5500000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select is(pg_temp.reward_item(public.get_my_rewards(), 'moon') ->> 'owned', 'true', 'the fourth consecutive week permanently unlocks Moon');
select is((pg_temp.reward_item(public.get_my_rewards(), 'a49') ->> 'expires_at')::timestamptz, now() - interval '1 minute' + interval '15 days', 'week four renews with no stacking');
select is((pg_temp.reward_item(public.get_my_rewards(), 'a49') ->> 'earned_at')::timestamptz, now() - interval '1 minute', 'repeated reads keep the original award');
select is(public.set_my_frame('moon') ->> 'frame_id', 'moon', 'unlocked Moon can be equipped');
reset role;

-- Backfill an older pair after a newer grant and a prior gap.
select pg_temp.reward_week('2025-02-01', now());
select pg_temp.reward_week('2025-02-08', now());
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a5500000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select is((pg_temp.reward_item(public.get_my_rewards(), 'a49') ->> 'earned_at')::timestamptz, now() - interval '1 minute', 'late older awards cannot replace the newer Flame grant');
reset role;
select is((select source_week from private.player_rewards where user_id = 'a5500000-0000-4000-8000-000000000001' and item_id = 'a49'), current_setting('reward.week')::date, 'latest source week is retained');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a5500000-0000-4000-8000-000000000002","role":"authenticated"}', true);
select is(public.get_my_rewards() ->> 'avatar_id', 'a07', 'another account has its own avatar');
select is(pg_temp.reward_item(public.get_my_rewards(), 'laurel') ->> 'progress', '0', 'another account sees none of the owners qualifying history');
select is(pg_temp.reward_item(public.get_my_rewards(), 'a49') ->> 'owned', 'false', 'another account has no Flame entitlement');
select throws_ok($$select public.set_my_frame('moon')$$, 'P0001', 'FRAME_LOCKED', 'another account cannot equip the owners Moon');
select is(public.join_room('928034', 'Other', 'a49') -> 'player' ->> 'avatar_id', 'a01', 'definer join rejects forged Flame');
reset role;

set local role service_role;
update public.players p set avatar_id = 'a49', frame_id = 'moon'
where p.room_id = pg_temp.reward_room_id(34) and p.user_id = 'a5500000-0000-4000-8000-000000000002';
reset role;
select is((select p.avatar_id || '/' || p.frame_id from public.players p where p.room_id = pg_temp.reward_room_id(34)
  and p.user_id = 'a5500000-0000-4000-8000-000000000002'), 'a01/plain', 'service-role writes are resolved by ownership');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a5500000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select is(public.join_room('928034', 'Owner', 'a07') -> 'player' ->> 'avatar_id', 'a49', 'waiting rejoin equips the current Flame');
reset role;
update public.rooms set status = 'active' where id = pg_temp.reward_room_id(34);
select pg_temp.add_reward_room(37, 'local', 'waiting', 0, 1);
update public.players set avatar_id = 'a49' where room_id = pg_temp.reward_room_id(37) and is_host;
insert into public.players (room_id, user_id, username, is_host, avatar_id, frame_id)
values (pg_temp.reward_room_id(37), 'a5500000-0000-4000-8000-000000000002', 'Local seat', false, 'a49', 'moon');
select is((select avatar_id || '/' || frame_id from public.players where room_id = pg_temp.reward_room_id(37) and is_host), 'a49/moon', 'Shared-Device host receives its equipped look');
select is((select avatar_id || '/' || frame_id from public.players where room_id = pg_temp.reward_room_id(37) and not is_host), 'a01/plain', 'other Shared-Device seats receive plain and no Flame');

update private.player_rewards set earned_at = now() - interval '16 days',
  expires_at = now() - interval '1 day' where user_id = 'a5500000-0000-4000-8000-000000000001' and item_id = 'a49';
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a5500000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select is(pg_temp.reward_item(public.get_my_rewards(), 'a49') ->> 'owned', 'false', 'Flame expires even while equipped');
select is(public.get_my_rewards() ->> 'flame_equipped', 'false', 'expired Flame is no longer equipped in the snapshot');
select is(public.get_my_rewards() ->> 'avatar_id', 'a07', 'expired Flame uses the stored fallback');
select throws_ok($$select public.set_my_flame(true, 'a07')$$, 'P0001', 'FLAME_LOCKED', 'expired Flame cannot be equipped again');
select is(public.set_my_frame('plain') ->> 'frame_id', 'plain', 'plain always remains selectable');
reset role;

update public.players set avatar_id = 'a07', frame_id = 'plain', is_online = true
where room_id = pg_temp.reward_room_id(34) and user_id = 'a5500000-0000-4000-8000-000000000001';
select is((select avatar_id || '/' || frame_id from public.players where room_id = pg_temp.reward_room_id(34) and is_host), 'a49/moon', 'active reconnect freezes expired Flame and the frame');
update public.rooms set status = 'finished' where id = pg_temp.reward_room_id(34);
update public.players set avatar_id = 'a07', frame_id = 'plain'
where room_id = pg_temp.reward_room_id(34) and user_id = 'a5500000-0000-4000-8000-000000000001';
select is((select avatar_id || '/' || frame_id from public.players where room_id = pg_temp.reward_room_id(34) and is_host), 'a49/moon', 'finished room retains the look');
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a5500000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('reward.rematch', public.create_rematch(
  pg_temp.reward_room_id(34), pg_temp.reward_room_id(38), 'animals', 3, 4, 60,
  'Owner', p_avatar_id => 'a49'
)::text, true);
select is(current_setting('reward.rematch')::jsonb -> 'players' -> 0 ->> 'avatar_id',
  'a07', 'the rematch resolves expired Flame against fresh ownership');
select is(current_setting('reward.rematch')::jsonb -> 'players' -> 0 ->> 'frame_id',
  'plain', 'the rematch takes the fresh frame rather than the frozen frame');
select is(public.join_room(
  current_setting('reward.rematch')::jsonb -> 'room' ->> 'room_code', 'Owner', 'a12'
) -> 'player' ->> 'avatar_id', 'a12', 'an old client can select an ordinary avatar after expiry');
select is(public.set_my_flame(false) ->> 'avatar_id', 'a07', 'disabling restores the ordinary avatar');
reset role;

delete from public.weekly_challenge_results
where user_id = 'a5500000-0000-4000-8000-000000000001'
  and week_start >= current_setting('reward.week')::date - 21;

set local role authenticated;
select is(pg_temp.reward_item(public.get_my_rewards(), 'moon') ->> 'owned',
  'true', 'Moon stays unlocked after streak history no longer qualifies');
reset role;

insert into public.weekly_challenge_results (user_id, week_start, challenge_key)
values ('a5500000-0000-4000-8000-000000000002', current_setting('reward.week')::date, 'score_points');
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a5500000-0000-4000-8000-000000000002","role":"authenticated"}', true);
select is(pg_temp.reward_item(public.get_my_rewards(), 'a49') ->> 'progress',
  '0', 'a single challenge does not qualify its week');
reset role;
insert into public.weekly_challenge_results (user_id, week_start, challenge_key)
values ('a5500000-0000-4000-8000-000000000002', current_setting('reward.week')::date, 'play_rounds');
set local role authenticated;
select is(pg_temp.reward_item(public.get_my_rewards(), 'a49') ->> 'progress',
  '1', 'one qualifying current week advances progress without an entitlement');
reset role;
select * from finish();
rollback;
