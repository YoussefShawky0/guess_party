begin;
set local search_path = public, extensions;
select plan(41);

create or replace function private.season_now()
returns timestamptz
language sql volatile
set search_path to ''
as $$
  select current_setting('expiry_test.season_now')::timestamptz;
$$;
select set_config('expiry_test.season_now', '2027-01-08 12:00:00+00', true);

create function pg_temp.expiry_id(p_kind integer, p_number integer)
returns uuid language sql immutable as $$
  select ('ea' || lpad(p_kind::text, 6, '0') || '-0000-4000-8000-' || lpad(p_number::text, 12, '0'))::uuid;
$$;

create function pg_temp.add_expiry_room(
  p_number integer, p_age interval, p_mode text default 'online'
) returns void language sql as $$
  insert into public.rooms (id, host_id, category, max_rounds, current_round, room_code, game_mode, created_at)
  values (pg_temp.expiry_id(1, p_number), pg_temp.expiry_id(2, 1), 'animals', 4, 1,
    (981000 + p_number)::text, p_mode, now() - p_age);
$$;

create function pg_temp.expiry_status(p_number integer) returns text language sql stable as $$
  select status from public.rooms where id = pg_temp.expiry_id(1, p_number);
$$;

create function pg_temp.add_expiry_player(
  p_room integer, p_user integer, p_age interval,
  p_online boolean default true, p_seat_age interval default interval '3 hours'
) returns void language sql as $$
  insert into public.players (id, room_id, user_id, username, is_host, is_online, score, created_at, last_seen_at)
  values (pg_temp.expiry_id(3, p_room * 10 + p_user), pg_temp.expiry_id(1, p_room),
    pg_temp.expiry_id(2, p_user), 'Seat ' || p_user, p_user = 1, p_online,
    (4 - p_user) * 10, now() - p_seat_age, now() - p_age);
$$;

-- current_round is already 1, so activating fixtures does not create a round.
create function pg_temp.add_expiry_rounds(p_room integer, p_finalized integer)
returns void language sql as $$
  insert into public.rounds (room_id, character_id, imposter_player_id, round_number,
    phase, phase_end_time, imposter_revealed, scores_finalized_at, created_at)
  select pg_temp.expiry_id(1, p_room), (select id from public.characters order by id limit 1),
    pg_temp.expiry_id(3, p_room * 10 + 1), n, case when n <= p_finalized then 'results' else 'voting' end,
    now(), n <= p_finalized, case when n <= p_finalized then now() - interval '3 hours' end,
    now() - interval '3 hours'
  from generate_series(1, p_finalized + 1) n;
$$;

insert into auth.users (id, aud, role, email, raw_user_meta_data)
select pg_temp.expiry_id(2, n), 'authenticated', 'authenticated',
  'expiry-' || n || '@example.test', jsonb_build_object('display_name', 'Seat ' || n)
from generate_series(1, 3) n;

select ok((
  select p.prosecdef and p.provolatile = 'v' and p.prorettype = 'integer'::regtype
    and 'search_path=""' = any(p.proconfig)
  from pg_proc p where p.oid = 'private.expire_abandoned_rooms()'::regprocedure
), 'sweep is a volatile integer definer with an empty search path');
select ok(not exists (
  select 1 from unnest(array['anon', 'authenticated', 'service_role']) role_name
  where has_function_privilege(role_name, 'private.expire_abandoned_rooms()', 'EXECUTE')
) and not exists (
  select 1 from pg_proc p
  cross join lateral aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) acl
  where p.oid = 'private.expire_abandoned_rooms()'::regprocedure and acl.grantee = 0
), 'PUBLIC, client roles and service_role have no sweep grant');
select ok(not exists (
  select 1 from unnest(array['anon', 'authenticated', 'service_role']) role_name
  where has_schema_privilege(role_name, 'cron', 'USAGE, CREATE')
), 'client roles and service_role have no cron schema access');
select ok(exists (
  select 1 from cron.job
  where jobname = 'expire-abandoned-rooms' and schedule = '*/10 * * * *'
    and username = 'postgres' and database = current_database()
    and active and command = 'select private.expire_abandoned_rooms()'
), 'the active expiry job runs every ten minutes');
select ok(exists (
  select 1 from cron.job
  where jobname = 'job-run-details-cleanup' and schedule = '0 0 * * *' and active
    and command = $$delete from cron.job_run_details where end_time < now() - interval '7 days'$$
), 'the active daily job removes run history after seven days');

set local role anon;
select throws_ok($$select private.expire_abandoned_rooms()$$, '42501', null, 'anon cannot execute the sweep');
select throws_ok($$select jobname from cron.job$$, '42501', null, 'anon cannot read cron jobs');
reset role;
set local role authenticated;
select throws_ok($$select private.expire_abandoned_rooms()$$, '42501', null, 'authenticated cannot execute the sweep');
select throws_ok($$select cron.schedule('* * * * *', 'select 1')$$,
  '42501', null, 'authenticated cannot schedule cron jobs');
reset role;

select pg_temp.add_expiry_room(n, interval '3 hours', case when n = 8 then 'local' else 'online' end)
from generate_series(1, 11) n;
select pg_temp.add_expiry_room(12, interval '0 minutes');
select pg_temp.add_expiry_room(13, interval '3 hours');

select pg_temp.add_expiry_player(1, 1, interval '59 minutes');
select pg_temp.add_expiry_player(2, 1, interval '61 minutes');
select pg_temp.add_expiry_player(3, 1, interval '119 minutes');
select pg_temp.add_expiry_player(4, n, interval '121 minutes') from generate_series(1, 3) n;
select pg_temp.add_expiry_player(5, 1, interval '0 minutes');
select pg_temp.add_expiry_player(6, 1, interval '3 hours');
select pg_temp.add_expiry_player(7, 1, interval '3 hours');
select pg_temp.add_expiry_player(7, 2, interval '0 minutes', false);
select pg_temp.add_expiry_player(8, 1, interval '3 hours');
select pg_temp.add_expiry_player(9, 1, interval '3 hours');
select pg_temp.add_expiry_player(11, 1, interval '0 minutes', false);
select pg_temp.add_expiry_player(13, 1, interval '0 minutes', false, interval '0 minutes');

insert into private.player_presence (player_id, last_seen_at)
values (pg_temp.expiry_id(3, 51), now() - interval '3 hours'),
       (pg_temp.expiry_id(3, 61), now()),
       (pg_temp.expiry_id(3, 72), now());
-- The room with a fresh survivor still contains a stale online player.
select pg_temp.add_expiry_player(6, 2, interval '3 hours');

update public.rooms set status = 'active' where id in (pg_temp.expiry_id(1, 3), pg_temp.expiry_id(1, 4));
update public.rooms set status = 'finished' where id = pg_temp.expiry_id(1, 9);
select pg_temp.add_expiry_rounds(4, 3);

create temporary table expiry_rounds_before as
select * from public.rounds where room_id = pg_temp.expiry_id(1, 4);

select is(private.expire_abandoned_rooms(), 5, 'the sweep finishes five abandoned online rooms');
select is(pg_temp.expiry_status(1), 'waiting', 'waiting room just inside 60 minutes stays open');
select is(pg_temp.expiry_status(2), 'finished', 'waiting room just past 60 minutes expires without private presence');
select is(pg_temp.expiry_status(3), 'active', 'active room just inside 120 minutes stays open');
select is(pg_temp.expiry_status(4), 'finished', 'active room just past 120 minutes expires');
select is((select count(*) from public.players where room_id = pg_temp.expiry_id(1, 4) and is_online),
  0::bigint, 'all stale seats in the expired active room go offline');
select is(pg_temp.expiry_status(5), 'waiting', 'the newer public heartbeat protects a waiting room');
select is(pg_temp.expiry_status(6), 'waiting', 'one fresh private heartbeat protects the whole room');
select is((select count(*) from public.players where room_id = pg_temp.expiry_id(1, 6) and is_online),
  2::bigint, 'the sweep leaves the stale seat online when a survivor protects the room');
select is(pg_temp.expiry_status(7), 'finished', 'a fresh offline seat cannot protect a room');
select is(pg_temp.expiry_status(8), 'waiting', 'an abandoned Shared-Device room stays open');
select is((select is_online from public.players where id = pg_temp.expiry_id(3, 91)), true,
  'the sweep leaves players in an already finished room alone');
select is(pg_temp.expiry_status(10), 'finished', 'an old zero-player room expires');
select is(pg_temp.expiry_status(11), 'finished', 'an old all-offline room expires despite a recent offline stamp');
select is(pg_temp.expiry_status(12), 'waiting', 'a newly created zero-player room stays open');
select is(pg_temp.expiry_status(13), 'waiting', 'a newly created offline seat protects an old room during setup');
select is((select array_agg(score order by id) from public.players where room_id = pg_temp.expiry_id(1, 4)),
  array[30, 20, 10], 'player scores remain unchanged');
select results_eq(
  $$select * from public.rounds where room_id = pg_temp.expiry_id(1, 4) order by round_number$$,
  $$select * from expiry_rounds_before order by round_number$$,
  'the unfinished round stays unfinalized and finalized rounds stay unchanged'
);
select is((select count(*) from private.season_receipts where room_id = pg_temp.expiry_id(1, 4)),
  3::bigint, 'a qualifying active room writes one receipt for each counted player');
select is(private.expire_abandoned_rooms(), 0, 'a second sweep does nothing');
select is((select count(*) from private.season_receipts where room_id = pg_temp.expiry_id(1, 4)),
  3::bigint, 'repeat sweeps do not duplicate receipts');

set local role authenticated;
select set_config('request.jwt.claim.sub', pg_temp.expiry_id(2, 1)::text, true);
with heartbeat as (
  update public.players set is_online = true, last_seen_at = now()
  where room_id = pg_temp.expiry_id(1, 4) and user_id = pg_temp.expiry_id(2, 1)
  returning 1
)
select is((select count(*) from heartbeat), 1::bigint, 'the late client heartbeat reaches its seat');
reset role;
select is(pg_temp.expiry_status(4), 'finished', 'a late client heartbeat cannot reopen an expired room');

-- Give the oldest rooms the largest IDs so selection cannot pass by ID alone.
select pg_temp.add_expiry_room(n, make_interval(hours => n)) from generate_series(21, 27) n;
select is(private.expire_abandoned_rooms(), 5, 'only five rooms are swept from a backlog');
select is(
  array(select n from generate_series(21, 27) n where pg_temp.expiry_status(n) = 'finished' order by n),
  array[23, 24, 25, 26, 27], 'the sweep selects the five oldest candidates'
);
select is(private.expire_abandoned_rooms(), 2, 'the next sweep finishes the two deferred rooms');

select pg_temp.add_expiry_room(31, interval '4 hours');
select pg_temp.add_expiry_player(31, 1, interval '4 hours');
select pg_temp.add_expiry_room(32, interval '4 hours');
select pg_temp.add_expiry_player(32, n, interval '4 hours') from generate_series(1, 3) n;
update public.rooms set status = 'active' where id = pg_temp.expiry_id(1, 32);
select pg_temp.add_expiry_rounds(32, 2);

-- Refuse only the first room's status transition, after its players update.
alter table public.rooms add constraint expiry_test_reject_finish
  check (id <> 'ea000001-0000-4000-8000-000000000031' or status <> 'finished');
select is(private.expire_abandoned_rooms(), 1, 'a room failure does not stop the next candidate');
select ok(pg_temp.expiry_status(31) = 'waiting' and
  (select is_online from public.players where id = pg_temp.expiry_id(3, 311)),
  'the failing room rolls back its player changes');
select is(pg_temp.expiry_status(32), 'finished', 'the next room finishes after the failure');
select is((select count(*) from private.season_receipts where room_id = pg_temp.expiry_id(1, 32)),
  0::bigint, 'an expired active room with only two finalized rounds earns no receipts');
alter table public.rooms drop constraint expiry_test_reject_finish;

-- Everyone's heartbeat failed, but the game goes on.
select pg_temp.add_expiry_room(41, interval '4 hours');
select pg_temp.add_expiry_player(41, n, interval '4 hours') from generate_series(1, 3) n;
update public.rooms set status = 'active' where id = pg_temp.expiry_id(1, 41);
select pg_temp.add_expiry_rounds(41, 1);
update public.rounds set created_at = now() where room_id = pg_temp.expiry_id(1, 41) and round_number = 2;
select private.expire_abandoned_rooms();
select is(pg_temp.expiry_status(41), 'active', 'a round that just began protects a room with stale heartbeats');
update public.rounds set created_at = now() - interval '3 hours' where room_id = pg_temp.expiry_id(1, 41);
update public.rounds set scores_finalized_at = now() where room_id = pg_temp.expiry_id(1, 41) and round_number = 1;
select private.expire_abandoned_rooms();
select is(pg_temp.expiry_status(41), 'active', 'a round that was just scored protects a room with stale heartbeats');

select * from finish();
rollback;
