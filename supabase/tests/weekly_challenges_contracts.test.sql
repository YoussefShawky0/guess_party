begin;
select plan(41);

set local timezone to 'UTC';

-- Accounts: Alice, Bob (accepted), Cara (pending), Dan, Eve, and an account
-- with no gameplay for isolated streak checks.
insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password, raw_user_meta_data, created_at, updated_at
)
select ('d8000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid,
       '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
       'wc-' || n || '@example.test', '', '{}', now(), now()
from generate_series(1, 6) accounts(n);

insert into public.friendships (user_low, user_high, requested_by, status, responded_at)
values
  ('d8000000-0000-4000-8000-000000000001', 'd8000000-0000-4000-8000-000000000002', 'd8000000-0000-4000-8000-000000000001', 'accepted', now()),
  ('d8000000-0000-4000-8000-000000000001', 'd8000000-0000-4000-8000-000000000003', 'd8000000-0000-4000-8000-000000000003', 'pending', null);

-- Access and empty response.
select ok(not has_function_privilege('anon', 'public.sync_my_weekly_challenges()', 'EXECUTE'),
  'anon cannot execute sync');
select is((
  select array_agg(r.rolname order by r.rolname)::text[]
  from pg_proc p
  cross join lateral aclexplode(p.proacl) a
  left join pg_roles r on r.oid = a.grantee
  where p.oid = 'public.sync_my_weekly_challenges()'::regprocedure and a.privilege_type = 'EXECUTE'
), array['authenticated', 'postgres', 'service_role'], 'RPC grants are exact, including no PUBLIC grant');
select ok(prosecdef and provolatile = 'v' and 'search_path=""' = any(proconfig),
  'sync is volatile, security definer and pins an empty search_path')
from pg_proc where oid = 'public.sync_my_weekly_challenges()'::regprocedure;

select is((
  select array_agg(distinct r.rolname order by r.rolname)::text[]
  from pg_proc p
  cross join lateral aclexplode(p.proacl) a
  left join pg_roles r on r.oid = a.grantee
  where p.oid in (
    'private.weekly_challenge_week_start(timestamptz)'::regprocedure,
    'private.weekly_challenge_week_bounds(date)'::regprocedure,
    'private.weekly_challenge_rotation(date)'::regprocedure,
    'private.weekly_challenge_metrics(uuid,date,date)'::regprocedure
  ) and a.privilege_type = 'EXECUTE'
), array['postgres'], 'private helpers have only postgres grants');
select ok(not exists (
  select 1 from unnest(array['anon', 'authenticated']) as roles(role_name)
  where has_table_privilege(roles.role_name, 'public.weekly_challenge_results',
    'SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER, MAINTAIN')
), 'client roles have no result table privileges');
select ok(relrowsecurity and not exists (
  select 1 from pg_policy where polrelid = c.oid
), 'results have RLS and no policies')
from pg_class c where c.oid = 'public.weekly_challenge_results'::regclass;
select ok(not exists (
  select 1 from pg_publication_tables
  where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'weekly_challenge_results'
), 'results are outside Realtime');

set local role anon;
select throws_ok($$select * from public.weekly_challenge_results$$,
  '42501', null, 'anon cannot read the result table');
reset role;
set local role authenticated;
select throws_ok($$select * from public.weekly_challenge_results$$,
  '42501', null, 'authenticated cannot read the result table');
select throws_ok($$insert into public.weekly_challenge_results default values$$,
  '42501', null, 'authenticated cannot write the result table');
select set_config('request.jwt.claims', '', true);
select set_config('request.jwt.claim.sub', '', true);
select throws_ok($$select public.sync_my_weekly_challenges()$$,
  '28000', 'AUTH_REQUIRED', 'sync requires an authenticated account');

select set_config('request.jwt.claim.sub', 'd8000000-0000-4000-8000-000000000001', true);
select set_config('wc.empty', public.sync_my_weekly_challenges()::text, true);
reset role;

select is(current_setting('wc.empty')::jsonb, jsonb_build_object(
  'week_start', w.week_start,
  'ends_in_seconds', ceil(extract(epoch from b.ends_at - now()))::integer,
  'streak', 0,
  'earned_count', 0,
  'challenges', (
    select jsonb_agg(jsonb_build_object('key', c.challenge_key, 'progress', 0,
      'target', c.target, 'earned', false) order by c.sort_order)
    from private.weekly_challenge_rotation(w.week_start) c
  ),
  'newly_earned', '[]'::jsonb
), 'an empty account gets the exact response with three ordered challenges')
from (select private.weekly_challenge_week_start(now()) as week_start) w
cross join lateral private.weekly_challenge_week_bounds(w.week_start) b;

-- Rotation and Cairo calendar.
select is((
  select array_agg(challenge_key order by sort_order)
  from private.weekly_challenge_rotation(date '2026-12-19')
), array['play_rounds', 'spot_impostor', 'different_players'], 'anchor week starts with slot zero in each group');
select is((
  select array_agg(challenge_key order by sort_order)
  from private.weekly_challenge_rotation(date '2026-12-12')
), array['play_categories', 'score_points', 'games_with_friend'], 'pre-anchor rotation uses floor and positive modulo');
select ok(not exists (
  select 1
  from generate_series(-6, 10) as offsets(i)
  cross join lateral private.weekly_challenge_rotation(date '2026-12-19' + i * 7) a
  join lateral private.weekly_challenge_rotation(date '2026-12-19' + (i + 1) * 7) b
    on b.sort_order = a.sort_order and b.challenge_key = a.challenge_key
), 'no group repeats across any pair of neighbours in 18 consecutive weeks');
select is((
  select jsonb_object_agg(c.challenge_key, c.target)
  from (
    select distinct r.challenge_key, r.target
    from generate_series(0, 17) as offsets(i)
    cross join lateral private.weekly_challenge_rotation(date '2026-12-19' + i * 7) r
  ) c
), '{"play_rounds":5,"play_games":2,"play_categories":2,"spot_impostor":2,"score_points":30,
      "different_players":3,"games_with_friend":1,"different_friends":2}'::jsonb, 'all eight targets match the plan');
select is(array[starts_at, ends_at], array[
  '2026-04-17 22:00:00+00'::timestamptz, '2026-04-24 21:00:00+00'::timestamptz
], 'the spring DST week runs for 167 hours')
from private.weekly_challenge_week_bounds(date '2026-04-18');
select is(array[starts_at, ends_at], array[
  '2026-10-23 21:00:00+00'::timestamptz, '2026-10-30 22:00:00+00'::timestamptz
], 'the autumn DST week runs for 169 hours')
from private.weekly_challenge_week_bounds(date '2026-10-24');
select is(array[
  private.weekly_challenge_week_start(ends_at - interval '1 microsecond'),
  private.weekly_challenge_week_start(ends_at)
], array[date '2026-04-18', date '2026-04-25'], 'Cairo weeks meet at a half-open boundary')
from private.weekly_challenge_week_bounds(date '2026-04-18');

-- Room 01 remains active. Its third qualifying round is in week -4, after
-- two in week -5 and one skipped vote. A later round in the current week
-- contributes only round metrics. Room 03 swaps Dan's seat for Eve.
insert into public.rooms (id, host_id, category, max_rounds, max_players, room_code, status, game_mode)
select ('d8100000-0000-4000-8000-' || lpad(f.code::text, 12, '0'))::uuid,
       'd8000000-0000-4000-8000-000000000001', f.category, f.max_rounds, 4, f.code::text, 'waiting', f.game_mode
from (values
  (988101, 'animals', 7, 'online'),
  (988102, 'football_players', 4, 'online'),
  (988103, 'animals', 3, 'online'),
  (988104, 'animals', 1, 'local'),
  (988105, 'animals', 5, 'online'),
  (988106, 'football_players', 3, 'online'),
  (988107, 'animals', 5, 'online'),
  (988108, 'animals', 1, 'online'),
  (988109, 'animals', 1, 'online'),
  (988110, 'animals', 1, 'online')
) f(code, category, max_rounds, game_mode);

insert into public.players (room_id, user_id, username, is_host, is_online)
select r.id, ('d8000000-0000-4000-8000-' || lpad(s.account_no::text, 12, '0'))::uuid,
       'Seat ' || seats.seat_no, seats.seat_no = 1, true
from public.rooms r
cross join generate_series(1, 4) seats(seat_no)
cross join lateral (select case when seats.seat_no = 4 and r.room_code in ('988103', '988106')
  then 5 else seats.seat_no end as account_no) s
where r.room_code between '988101' and '988110';

-- Set the round number before inserting rounds so the first-round trigger
-- leaves the fixtures alone, as in the friend-history contract.
update public.rooms
set status = case when room_code = '988101' then 'active' else 'finished' end, current_round = max_rounds
where room_code between '988101' and '988110';

create temp table wc_rounds as
select r.id as room_id, f.round_number, f.outcome,
       case when f.outcome = 'unfinalized' then null
            when f.week_offset = -5 then b.ends_at - interval '1 second'
            else b.starts_at end as finalized_at
from (values
  (988101, 1, -5, 'correct'), (988101, 2, -5, 'correct'),
  (988101, 3, -4, 'skip_mine'), (988101, 4, -4, 'correct'), (988101, 5, -4, 'correct'),
  (988101, 6,  0, 'correct'), (988101, 7,  1, 'correct'),
  (988102, 1,  0, 'correct'), (988102, 2,  0, 'escape'),
  (988102, 3,  0, 'caught'),  (988102, 4,  0, 'tie'),
  (988103, 1,  0, 'correct'), (988103, 2,  0, 'correct'), (988103, 3,  0, 'miss_friend'),
  (988104, 1,  0, 'correct'),
  (988105, 1,  0, 'skip_mine'), (988105, 2,  0, 'few'),
  (988105, 3,  0, 'unfinalized'), (988105, 4,  0, 'miss_mine'), (988105, 5,  0, 'outside_voter'),
  (988106, 1, -4, 'correct'), (988106, 2, -4, 'correct'), (988106, 3, -4, 'correct'),
  (988107, 1, -5, 'correct'), (988107, 2, -5, 'correct'), (988107, 3, -5, 'correct'),
  (988107, 4, -5, 'correct'), (988107, 5, -5, 'correct'),
  (988108, 1, -3, 'escape'), (988109, 1, -2, 'caught'), (988110, 1, -1, 'tie')
) f(code, round_number, week_offset, outcome)
join public.rooms r on r.room_code = f.code::text
cross join lateral private.weekly_challenge_week_bounds(private.weekly_challenge_week_start(now()) + f.week_offset * 7) b;

insert into public.rounds (room_id, imposter_player_id, character_id, round_number,
                           phase, phase_end_time, imposter_revealed, scores_finalized_at)
select r.id, impostor.id, chosen_character.id, f.round_number,
       case when f.finalized_at is null then 'voting' else 'results' end,
       coalesce(f.finalized_at, now()), f.finalized_at is not null, f.finalized_at
from wc_rounds f
join public.rooms r on r.id = f.room_id
join public.players impostor on impostor.room_id = r.id and impostor.username =
  case when f.outcome in ('escape', 'caught', 'tie') then 'Seat 1' else 'Seat 3' end
cross join lateral (
  select c.id from public.characters c where c.category = r.category order by c.id limit 1
) chosen_character;

-- The insert trigger snapshots all four seats. Remove the missed seats
-- before inserting votes, including two deliberately inconsistent ballots.
delete from public.round_participants rp
using wc_rounds f, public.rounds rd, public.players p
where rd.room_id = f.room_id and rd.round_number = f.round_number
  and rp.round_id = rd.id and rp.player_id = p.id
  and ( (f.outcome = 'miss_mine' and p.username = 'Seat 1')
     or (f.outcome in ('miss_friend', 'outside_voter') and p.username = 'Seat 2')
     or (f.outcome = 'caught' and p.username = 'Seat 2' and f.room_id =
          'd8100000-0000-4000-8000-000000988102') );

insert into public.votes (round_id, voter_player_id, voted_player_id)
select rd.id, voter.id, target.id
from wc_rounds f
join public.rounds rd on rd.room_id = f.room_id and rd.round_number = f.round_number
cross join generate_series(1, 4) seats(seat_no)
join public.players voter on voter.room_id = f.room_id and voter.username = 'Seat ' || seats.seat_no
join public.players target on target.room_id = f.room_id and target.username = 'Seat ' ||
  case
    when f.outcome = 'caught' then case when seats.seat_no = 1 then 3 else 1 end
    when f.outcome in ('escape', 'tie') then case when seats.seat_no in (1, 4) then 3 else 1 end
    when seats.seat_no = 3 then 4
    else 3
  end
where not (f.outcome = 'skip_mine' and seats.seat_no = 1)
  and not (f.outcome = 'few' and seats.seat_no > 2)
  and not (f.outcome in ('escape', 'miss_friend') and seats.seat_no = 2)
  and not (f.outcome = 'outside_voter' and seats.seat_no = 4)
  and not (f.outcome = 'caught' and seats.seat_no = 2 and f.room_id =
    'd8100000-0000-4000-8000-000000988102');

create temp table wc_metrics as
select m.*
from private.weekly_challenge_metrics('d8000000-0000-4000-8000-000000000001', private.weekly_challenge_week_start(now()) - 28, private.weekly_challenge_week_start(now())) m;

select is(metrics, '{
  "play_rounds":8,"play_games":2,"play_categories":2,"spot_impostor":5,"score_points":90,
  "games_with_friend":1,"different_players":4,"different_friends":1
}'::jsonb, 'all current metrics exclude the invalid rounds, count the active room and deduplicate accounts')
from wc_metrics where week_start = private.weekly_challenge_week_start(now());
select is(metrics, '{
  "play_rounds":5,"play_games":2,"play_categories":2,"spot_impostor":5,"score_points":50,
  "games_with_friend":2,"different_players":4,"different_friends":1
}'::jsonb, 'the cross-week game counts once at its third qualifying round, even from before the scan window')
from wc_metrics where week_start = private.weekly_challenge_week_start(now()) - 28;
select is((
  select array_agg((metrics ->> 'score_points')::integer order by week_start)
  from wc_metrics where week_start between private.weekly_challenge_week_start(now()) - 21 and private.weekly_challenge_week_start(now()) - 7
), array[20, 0, 20], 'an escape earns 20, a unique catch earns 0, and a tie at the top earns 20');
select is(metrics -> 'play_games', '1'::jsonb, 'the old week counts its own game and leaves the cross-week game to week -4')
from private.weekly_challenge_metrics('d8000000-0000-4000-8000-000000000001', private.weekly_challenge_week_start(now()) - 35, private.weekly_challenge_week_start(now()) - 35);

-- Give Alice two accepted friends so every rotation can be earned from these
-- same fixtures. The original pending request stays pending.
insert into public.friendships (user_low, user_high, requested_by, status, responded_at)
values ('d8000000-0000-4000-8000-000000000001', 'd8000000-0000-4000-8000-000000000005', 'd8000000-0000-4000-8000-000000000005', 'accepted', now());

select is((select count(*) from public.weekly_challenge_results where user_id = 'd8000000-0000-4000-8000-000000000001'),
  0::bigint, 'gameplay alone stores no awards');
set local role authenticated;
select set_config('wc.first', public.sync_my_weekly_challenges()::text, true);
select set_config('wc.second', public.sync_my_weekly_challenges()::text, true);
reset role;

select is(current_setting('wc.first')::jsonb -> 'challenges', (
  select jsonb_agg(jsonb_build_object('key', c.challenge_key, 'progress', c.target,
    'target', c.target, 'earned', true) order by c.sort_order)
  from private.weekly_challenge_rotation(private.weekly_challenge_week_start(now())) c
), 'all current challenges earn and progress is capped');
select is(current_setting('wc.first')::jsonb -> 'newly_earned', (
  select jsonb_agg(c.challenge_key order by c.sort_order)
  from private.weekly_challenge_rotation(private.weekly_challenge_week_start(now())) c
), 'only the three newly inserted current keys are announced, in challenge order');
select is(current_setting('wc.second')::jsonb -> 'newly_earned', '[]'::jsonb, 'a second sync announces nothing');
select is((
  select count(*) from public.weekly_challenge_results
  where user_id = 'd8000000-0000-4000-8000-000000000001' and week_start = private.weekly_challenge_week_start(now())
), 3::bigint, 'each current award is stored once');
select is((
  select array_agg(r.challenge_key order by r.challenge_key) from public.weekly_challenge_results r
  where r.user_id = 'd8000000-0000-4000-8000-000000000001' and r.week_start = private.weekly_challenge_week_start(now()) - 28
), (
  select array_agg(c.challenge_key order by c.challenge_key)
  from private.weekly_challenge_rotation(private.weekly_challenge_week_start(now()) - 28) c
), 'sync backfills the four-week-old awards for their own rotation');
select is((
  select count(*) from public.weekly_challenge_results
  where user_id = 'd8000000-0000-4000-8000-000000000001' and week_start < private.weekly_challenge_week_start(now()) - 28
), 0::bigint, 'sync never awards week -5 even when its gameplay reached a target');

-- Ensure an already-earned friend challenge is present for every rotation.
-- In weeks where gameplay earned it, leave that original row in place.
create temp table wc_friend_award as
select w.week_start, c.challenge_key
from generate_series(0, 4) as offsets(week_offset)
cross join lateral (
  select private.weekly_challenge_week_start(now()) - offsets.week_offset * 7 as week_start
) w
cross join lateral private.weekly_challenge_rotation(w.week_start) c
where c.challenge_key = 'games_with_friend'
order by w.week_start desc
limit 1;

insert into public.weekly_challenge_results (user_id, week_start, challenge_key)
select 'd8000000-0000-4000-8000-000000000001', w.week_start, w.challenge_key
from wc_friend_award w
on conflict do nothing;

delete from public.friendships where user_low = 'd8000000-0000-4000-8000-000000000001' and status = 'accepted';
select is(metrics -> 'different_friends', '0'::jsonb, 'live friend progress drops after removing accepted edges')
from private.weekly_challenge_metrics('d8000000-0000-4000-8000-000000000001', private.weekly_challenge_week_start(now()), private.weekly_challenge_week_start(now()));
set local role authenticated;
select set_config('wc.removed', public.sync_my_weekly_challenges()::text, true);
reset role;
select is(current_setting('wc.removed')::jsonb -> 'challenges',
  current_setting('wc.first')::jsonb -> 'challenges', 'earned awards stay full after friendships are removed');
select is(current_setting('wc.removed')::jsonb -> 'earned_count', '3'::jsonb, 'a perfect week has three earned');
select is((
  select count(*) from wc_friend_award w
  join public.weekly_challenge_results r using (week_start, challenge_key)
  where r.user_id = 'd8000000-0000-4000-8000-000000000001'
), 1::bigint, 'sync retains a stored friend award after accepted edges disappear');

-- Two completed prior weeks, then a one-award week and a completed week
-- behind that gap. The current week begins with one stored award.
insert into public.weekly_challenge_results (user_id, week_start, challenge_key)
select 'd8000000-0000-4000-8000-000000000006', w.week_start, c.challenge_key
from (values (-4, 2), (-3, 1), (-2, 2), (-1, 2), (0, 1)) f(week_offset, earned_count)
cross join lateral (select private.weekly_challenge_week_start(now()) + f.week_offset * 7 as week_start) w
cross join lateral private.weekly_challenge_rotation(w.week_start) c
where c.sort_order <= f.earned_count;

set local role authenticated;
select set_config('request.jwt.claim.sub', 'd8000000-0000-4000-8000-000000000006', true);
select set_config('wc.one', public.sync_my_weekly_challenges()::text, true);
reset role;
select is(current_setting('wc.one')::jsonb -> 'streak', '2'::jsonb,
  'one award this week preserves the two-week streak, and one award in week -3 breaks it');

insert into public.weekly_challenge_results (user_id, week_start, challenge_key)
values ('d8000000-0000-4000-8000-000000000006', private.weekly_challenge_week_start(now()), 'future_challenge');
set local role authenticated;
select set_config('wc.two', public.sync_my_weekly_challenges()::text, true);
reset role;
select is(current_setting('wc.two')::jsonb -> 'streak', '3'::jsonb, 'two awards this week extend the streak');
select is(current_setting('wc.two')::jsonb -> 'earned_count', '2'::jsonb, 'earned count includes stored unknown keys');

insert into public.weekly_challenge_results (user_id, week_start, challenge_key)
select 'd8000000-0000-4000-8000-000000000006', w.week_start, c.challenge_key
from generate_series(1, 53) as offsets(week_offset)
cross join lateral (select private.weekly_challenge_week_start(now()) - offsets.week_offset * 7 as week_start) w
cross join lateral private.weekly_challenge_rotation(w.week_start) c
where c.sort_order <= 2
on conflict do nothing;
set local role authenticated;
select set_config('wc.long', public.sync_my_weekly_challenges()::text, true);
reset role;
select is(current_setting('wc.long')::jsonb -> 'streak', '53'::jsonb,
  'streak considers up to 52 prior weeks plus the completed current week');

delete from auth.users where id = 'd8000000-0000-4000-8000-000000000005';
select is((
  select count(*) from public.weekly_challenge_results
  where user_id = 'd8000000-0000-4000-8000-000000000001' and week_start = private.weekly_challenge_week_start(now())
), 3::bigint, 'deleting a teammate does not delete the award owner''s rows');
delete from auth.users where id = 'd8000000-0000-4000-8000-000000000001';
select is((select count(*) from public.weekly_challenge_results where user_id = 'd8000000-0000-4000-8000-000000000001'),
  0::bigint, 'deleting the award owner cascades to all their result rows');
select ok(exists (select 1 from public.weekly_challenge_results where user_id = 'd8000000-0000-4000-8000-000000000006'),
  'deleting another account leaves unrelated results intact');

select * from finish();
rollback;
