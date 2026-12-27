begin;
select plan(118);

set local timezone to 'UTC';

-- Isolated fixture IDs and six-digit room codes. All windows are relative
-- to the test transaction, with a margin around the wall-clock RPC reads.
create function pg_temp.gc_user(n integer) returns uuid language sql immutable as $$
  select ('d9000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid;
$$;
create function pg_temp.gc_room(n integer) returns uuid language sql immutable as $$
  select ('d9100000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid;
$$;
create function pg_temp.gc_cup(n integer) returns uuid language sql stable as $$
  select case when n = 1 then current_setting('gc.main_id')::uuid
    else ('d9200000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid end;
$$;
create function pg_temp.gc_code(n integer) returns text language sql immutable as $$
  select 'GCUP' || translate(lpad(n::text, 4, '0'), '0123456789', 'ABCDEFGHJK');
$$;

insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password, raw_user_meta_data, created_at, updated_at
)
select pg_temp.gc_user(n), '00000000-0000-0000-0000-000000000000',
       'authenticated', 'authenticated', 'gc-' || n || '@example.test', '',
       jsonb_build_object('display_name', case n when 1 then 'Ada' when 2 then 'Ben'
         when 3 then 'Cy' when 4 then 'Dee' else 'Player ' || n end, 'avatar_id', 'a03'),
       now(), now()
from generate_series(1, 18) accounts(n);

create temp table gc_routines as
select ('public.' || sig)::regprocedure as oid, true as exposed
from unnest(array['create_cup(text)', 'join_cup(text)', 'leave_cup(uuid)', 'get_my_cups()',
  'get_cup(uuid)', 'set_room_cup(uuid,uuid)', 'get_room_cup(uuid)']) r(sig)
union all
select ('private.' || sig)::regprocedure, false
from unnest(array['lock_cup_account(uuid)', 'cup_standings(uuid)', 'record_cup_game(uuid,uuid)',
  'sync_cup(uuid,timestamptz)']) r(sig);

create temp table gc_tables as
select ('public.' || name)::regclass as oid, name
from unnest(array['cups','cup_members','cup_rooms','cup_games','cup_results']) t(name);

select ok(not exists (
  select 1 from gc_routines r join pg_proc p on p.oid = r.oid
  where (select array_agg(coalesce(roles.rolname::text, 'PUBLIC') order by roles.rolname)
    from aclexplode(p.proacl) a left join pg_roles roles on roles.oid = a.grantee
    where a.privilege_type = 'EXECUTE') is distinct from
      case when r.exposed then array['authenticated','postgres','service_role'] else array['postgres'] end
), 'every cup routine has the exact execution ACL');
select ok(not exists (
  select 1 from gc_routines r join pg_proc p on p.oid = r.oid
  where p.prosecdef is distinct from r.exposed
     or not coalesce('search_path=""' = any(p.proconfig), false)
), 'cup routines pin an empty search path and the RPCs use security definer');
select ok(not exists (
  select 1 from gc_tables t cross join unnest(array['anon','authenticated','service_role']) roles(role_name)
  where has_table_privilege(roles.role_name, t.oid::oid,
    'SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER, MAINTAIN')
), 'cup tables have no direct Data API role privileges');
select ok(not exists (
  select 1 from gc_tables t join pg_class c on c.oid = t.oid
  where not c.relrowsecurity or exists (select 1 from pg_policy p where p.polrelid = c.oid)
), 'all five cup tables have RLS and no policies');
select ok(not exists (
  select 1 from gc_tables t join pg_publication_tables p on p.tablename = t.name
  where p.pubname = 'supabase_realtime' and p.schemaname = 'public'
), 'cup tables are outside Realtime');

set local role anon;
select throws_ok('select public.get_my_cups()', '42501', null, 'anon cannot call a cup RPC');
select throws_ok('select * from public.cups', '42501', null, 'anon cannot read a cup table');
reset role;

set local role authenticated;
select throws_ok('select * from public.cup_results', '42501', null, 'authenticated cannot read results');
select throws_ok('insert into public.cups default values', '42501', null, 'authenticated cannot write cups');
select set_config('request.jwt.claims', '', true);
select set_config('request.jwt.claim.sub', '', true);
select throws_ok('select public.create_cup(null)', '28000', 'AUTH_REQUIRED', 'create requires auth');
select throws_ok('select public.join_cup(null)', '28000', 'AUTH_REQUIRED', 'join requires auth');
select throws_ok('select public.leave_cup(null)', '28000', 'AUTH_REQUIRED', 'leave requires auth');
select throws_ok('select public.get_my_cups()', '28000', 'AUTH_REQUIRED', 'list requires auth');
select throws_ok('select public.get_cup(null)', '28000', 'AUTH_REQUIRED', 'detail requires auth');
select throws_ok('select public.set_room_cup(null, null)', '28000', 'AUTH_REQUIRED', 'picker requires auth');
select throws_ok('select public.get_room_cup(null)', '28000', 'AUTH_REQUIRED', 'room lookup requires auth');

select set_config('request.jwt.claim.sub', 'd9000000-0000-4000-8000-000000000001', true);
select is(public.get_my_cups(), '{"running":[],"finished":[]}'::jsonb, 'new account has exact empty list');
select throws_ok('select public.create_cup(null)', 'P0001', 'INVALID_CUP_NAME', 'null name');
select throws_ok($$select public.create_cup('   ')$$, 'P0001', 'INVALID_CUP_NAME', 'blank name');
select throws_ok($$select public.create_cup(' X ')$$, 'P0001', 'INVALID_CUP_NAME', 'one character after trim');
select throws_ok($$select public.create_cup(repeat('a', 25))$$, 'P0001', 'INVALID_CUP_NAME', '25 characters');
select throws_ok($$select public.create_cup(E'Friday\tCup')$$, 'P0001', 'INVALID_CUP_NAME', 'control character');
select throws_ok($$select public.create_cup(E'Cup\n')$$, 'P0001', 'INVALID_CUP_NAME', 'leading or trailing controls are rejected');
select lives_ok($$select public.create_cup('  AB  ')$$, 'two characters after trim are accepted');
select lives_ok($$select public.create_cup(repeat('é', 24))$$, '24 characters are accepted, even with multibyte text');
select set_config('gc.created', public.create_cup('  Friday  ')::text, true);
select set_config('gc.main_id', current_setting('gc.created')::jsonb ->> 'id', true);
reset role;

select is(current_setting('gc.created')::jsonb, jsonb_build_object('id', c.id), 'create returns only an id')
from public.cups c where c.id = pg_temp.gc_cup(1);
select is(c.name, 'Friday', 'name is stored trimmed') from public.cups c where c.id = pg_temp.gc_cup(1);
select is(c.ends_at - c.created_at, interval '14 days', 'cup lasts 14 days')
from public.cups c where c.id = pg_temp.gc_cup(1);
select ok(c.code ~ '^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{8}$', 'code uses the friend alphabet')
from public.cups c where c.id = pg_temp.gc_cup(1);
select ok(exists (
  select 1 from public.cup_members m join public.cups c on c.id = m.cup_id
  where c.id = pg_temp.gc_cup(1) and m.user_id = c.created_by
    and m.joined_at = c.created_at and m.left_at is null
), 'creator has an ordinary active membership');
select set_config('gc.main_code', (select code from public.cups where id = pg_temp.gc_cup(1)), true);

insert into public.cups (id, name, code, created_by, created_at, ends_at)
select pg_temp.gc_cup(n), 'Cup ' || n, pg_temp.gc_code(n), pg_temp.gc_user(owner_no),
       finish - interval '14 days', finish
from (values (2, 1, now() + interval '3 days'), (3, 1, now() + interval '4 days'),
             (4, 18, now() + interval '1 day'), (5, 1, now() - interval '1 day'),
             (101, 1, now() - interval '2 days'), (102, 1, now() - interval '3 days'),
             (103, 1, now() - interval '4 days'), (104, 1, now() - interval '5 days')) f(n, owner_no, finish);

insert into public.cup_members (cup_id, user_id, joined_at)
select c.id, pg_temp.gc_user(a.n), c.created_at
from public.cups c cross join generate_series(1, 4) a(n)
where c.id in (pg_temp.gc_cup(101), pg_temp.gc_cup(102), pg_temp.gc_cup(103), pg_temp.gc_cup(104));
insert into public.cup_members (cup_id, user_id, joined_at)
select c.id, c.created_by, c.created_at
from public.cups c where c.id in (pg_temp.gc_cup(2), pg_temp.gc_cup(3), pg_temp.gc_cup(4), pg_temp.gc_cup(5));

select throws_ok('select public.create_cup(''Sixth'')', 'P0001', 'CUP_LIMIT_REACHED', 'a sixth running cup cannot be created');
select throws_ok(format('select public.join_cup(%L)', pg_temp.gc_code(4)),
  'P0001', 'CUP_LIMIT_REACHED', 'joining a sixth running cup also fails');
select is(public.join_cup(current_setting('gc.main_code')),
  jsonb_build_object('id', pg_temp.gc_cup(1)), 'an existing member can join again at the running limit');
select throws_ok('select public.join_cup(''IO01'')', 'P0001', 'CUP_NOT_FOUND', 'malformed code uses the common error');
-- Pick a well-formed code absent from both fixtures and randomly generated cups.
select throws_ok(format('select public.join_cup(%L)', k.code), 'P0001', 'CUP_NOT_FOUND', 'unknown code')
from (select pg_temp.gc_code(n) as code from generate_series(600, 620) a(n)
      where not exists (select 1 from public.cups c where c.code = pg_temp.gc_code(n)) limit 1) k;
select throws_ok(format('select public.join_cup(%L)', pg_temp.gc_code(5)),
  'P0001', 'CUP_NOT_FOUND', 'even an existing member cannot join an ended cup');

select set_config('request.jwt.claim.sub', pg_temp.gc_user(2)::text, true);
select is(public.join_cup(' ' || lower(substr(current_setting('gc.main_code'), 1, 4)) || E'-\t'
    || lower(substr(current_setting('gc.main_code'), 5)) || ' '),
  jsonb_build_object('id', pg_temp.gc_cup(1)), 'join normalises spaces, hyphens and case and returns only an id');
select is(public.join_cup(current_setting('gc.main_code')),
  jsonb_build_object('id', pg_temp.gc_cup(1)), 'repeat join returns the same id');
select is((select count(*) from public.cup_members where cup_id = pg_temp.gc_cup(1) and user_id = pg_temp.gc_user(2)),
  1::bigint, 'repeat join creates only one membership');
select throws_ok('select public.get_cup(null)', 'P0001', 'CUP_NOT_FOUND', 'unknown cup id');
select throws_ok(format('select public.get_cup(%L)', pg_temp.gc_cup(2)),
  'P0001', 'CUP_NOT_FOUND', 'detail hides non-member cups');
select throws_ok(format('select public.leave_cup(%L)', pg_temp.gc_cup(2)),
  'P0001', 'CUP_NOT_FOUND', 'a non-member cannot leave someone else’s cup');

-- Fill a separate cup through the RPC. It has the owner plus eleven joiners.
do $$
begin
  for n in 2..12 loop
    perform set_config('request.jwt.claim.sub', pg_temp.gc_user(n)::text, true);
    perform public.join_cup(pg_temp.gc_code(4));
  end loop;
end;
$$;
select is((select count(*) from public.cup_members where cup_id = pg_temp.gc_cup(4) and left_at is null),
  12::bigint, 'twelfth active member is accepted');
select set_config('request.jwt.claim.sub', pg_temp.gc_user(13)::text, true);
select throws_ok(format('select public.join_cup(%L)', pg_temp.gc_code(4)), 'P0001', 'CUP_FULL', 'thirteenth active member is rejected');
select set_config('request.jwt.claim.sub', pg_temp.gc_user(12)::text, true);
select is(public.leave_cup(pg_temp.gc_cup(4)), '{"status":"left"}'::jsonb, 'leave returns exact status');
select is(public.leave_cup(pg_temp.gc_cup(4)), '{"status":"left"}'::jsonb, 'leave is idempotent');
select set_config('request.jwt.claim.sub', pg_temp.gc_user(13)::text, true);
select is(public.join_cup(pg_temp.gc_code(4)), jsonb_build_object('id', pg_temp.gc_cup(4)), 'a left member frees a seat');

-- Use a non-host rooms.host_id to exercise the same authority as start_game.
insert into public.rooms (id, host_id, category, max_rounds, max_players, room_code, status, game_mode)
select pg_temp.gc_room(n), pg_temp.gc_user(5), 'animals', 3, 5, (989200 + n)::text, 'waiting',
       case when n = 2 then 'local' else 'online' end
from generate_series(1, 3) r(n);
insert into public.players (room_id, user_id, username, is_host, is_online)
select pg_temp.gc_room(r.n), pg_temp.gc_user(a.n), 'Seat ' || a.n, a.n = 1, true
from generate_series(1, 3) r(n) cross join generate_series(1, 5) a(n);
update public.rooms set status = 'active', current_round = 1 where id = pg_temp.gc_room(3);

select set_config('request.jwt.claim.sub', pg_temp.gc_user(2)::text, true);
select throws_ok(format('select public.set_room_cup(%L,%L)', pg_temp.gc_room(1), pg_temp.gc_cup(1)),
  'P0001', 'CUP_ROOM_LOCKED', 'a cup member who is not the host cannot choose');
select set_config('request.jwt.claim.sub', pg_temp.gc_user(1)::text, true);
select is(public.get_room_cup(pg_temp.gc_room(1)),
  '{"cup":null,"is_member":false,"members_in_room":0,"result":null}'::jsonb, 'room without a cup has the exact empty shape');
select throws_ok(format('select public.set_room_cup(%L,%L)', pg_temp.gc_room(1), pg_temp.gc_cup(4)),
  'P0001', 'CUP_NOT_FOUND', 'host cannot choose a cup they are not in');
select throws_ok(format('select public.set_room_cup(%L,%L)', pg_temp.gc_room(1), pg_temp.gc_cup(5)),
  'P0001', 'CUP_NOT_FOUND', 'host cannot choose an ended cup');
select throws_ok(format('select public.set_room_cup(%L,%L)', pg_temp.gc_room(2), pg_temp.gc_cup(1)),
  'P0001', 'CUP_ROOM_LOCKED', 'shared-device room cannot choose a cup');
select throws_ok(format('select public.set_room_cup(%L,%L)', pg_temp.gc_room(3), pg_temp.gc_cup(1)),
  'P0001', 'CUP_ROOM_LOCKED', 'active room cannot choose a cup');
select is(public.set_room_cup(pg_temp.gc_room(1), pg_temp.gc_cup(1)), jsonb_build_object(
  'cup', jsonb_build_object('id', pg_temp.gc_cup(1), 'name', 'Friday'),
  'is_member', true, 'members_in_room', 2, 'result', null), 'waiting online host picks a cup and gets the exact room shape');
select is(public.set_room_cup(pg_temp.gc_room(1), pg_temp.gc_cup(2)), jsonb_build_object(
  'cup', jsonb_build_object('id', pg_temp.gc_cup(2), 'name', 'Cup 2'),
  'is_member', true, 'members_in_room', 1, 'result', null), 'host can replace their choice');
select is((select count(*) from public.cup_rooms where room_id = pg_temp.gc_room(1)), 1::bigint, 'one room has one cup');
select is(public.set_room_cup(pg_temp.gc_room(1), null),
  '{"cup":null,"is_member":false,"members_in_room":0,"result":null}'::jsonb, 'host can clear their choice');
select public.set_room_cup(pg_temp.gc_room(1), pg_temp.gc_cup(1));
update public.rooms set status = 'active', current_round = 1 where id = pg_temp.gc_room(1);
select throws_ok(format('select public.set_room_cup(%L,%L)', pg_temp.gc_room(1), pg_temp.gc_cup(2)),
  'P0001', 'CUP_ROOM_LOCKED', 'an active room cannot change an existing choice');
select throws_ok(format('select public.set_room_cup(%L,null)', pg_temp.gc_room(1)),
  'P0001', 'CUP_ROOM_LOCKED', 'an active room cannot clear an existing choice');
select set_config('request.jwt.claim.sub', pg_temp.gc_user(5)::text, true);
select is(public.get_room_cup(pg_temp.gc_room(1)), jsonb_build_object(
  'cup', jsonb_build_object('id', pg_temp.gc_cup(1), 'name', 'Friday'),
  'is_member', false, 'members_in_room', 2, 'result', null), 'a room player outside the cup sees only the room view');
select set_config('request.jwt.claim.sub', pg_temp.gc_user(6)::text, true);
select throws_ok(format('select public.get_room_cup(%L)', pg_temp.gc_room(1)),
  'P0001', 'CUP_NOT_FOUND', 'a non-player receives no room cup information');

-- Store finished fixtures around the existing snapshot and first-round triggers.
-- For the main cup the first two members precede the others by a day.
update public.cups set created_at = now() - interval '12 days', ends_at = now() + interval '2 days'
where id = pg_temp.gc_cup(1);
update public.cup_members set joined_at = now() - interval '6 days' where cup_id = pg_temp.gc_cup(1);
insert into public.cup_members (cup_id, user_id, joined_at)
select pg_temp.gc_cup(1), pg_temp.gc_user(n), now() - interval '5 days' from unnest(array[3,4,6]) a(n);

create function pg_temp.gc_game(
  room_no integer, cup_no integer, scores integer[], defect text default ''
) returns void language plpgsql as $$
declare
  v_room uuid := pg_temp.gc_room(room_no);
  v_cup uuid := pg_temp.gc_cup(cup_no);
  v_rounds integer := case defect when 'two rounds' then 2 when 'over end' then 4 else 3 end;
  v_end timestamptz;
  v_start timestamptz;
begin
  select ends_at into v_end from public.cups where id = v_cup;
  v_start := case when cup_no = 1 and defect = 'late join' then now() - interval '5 days'
                  when cup_no < 100 then now() - interval '4 days'
                  else v_end - interval '1 day' end;
  insert into public.rooms (id, host_id, category, max_rounds, max_players, room_code, status, game_mode)
  values (v_room, pg_temp.gc_user(1), 'animals', v_rounds, 5, (989200 + room_no)::text,
    'waiting', case when defect = 'local' then 'local' else 'online' end);

  insert into public.players (room_id, user_id, username, is_host, is_online, score)
  select v_room, pg_temp.gc_user(case when defect = 'two members' and n in (3,4) then n + 5 else n end),
    'Seat ' || n, n = 1, true, coalesce(scores[n], 0)
  from generate_series(1, 5) a(n);

  insert into public.cup_rooms (room_id, cup_id, chosen_at)
  values (v_room, v_cup, v_start - interval '1 hour');
  update public.rooms set status = case when defect = 'active' then 'active' else 'finished' end,
    current_round = v_rounds where id = v_room;

  insert into public.rounds (room_id, imposter_player_id, character_id, round_number,
    phase, phase_end_time, created_at, scores_finalized_at, imposter_revealed)
  select v_room, p.id, c.id, a.n,
    case when defect = 'unfinalized' and a.n = 3 then 'voting' else 'results' end,
    v_start + a.n * interval '1 minute',
    v_start + (a.n - 1) * interval '1 minute',
    case when defect = 'unfinalized' and a.n = 3 then null
         when defect = 'over end' and a.n = 4 then v_end + interval '1 second'
         else v_start + a.n * interval '1 minute' end,
    not (defect = 'unfinalized' and a.n = 3)
  from generate_series(1, v_rounds) a(n)
  join public.players p on p.room_id = v_room and p.username = 'Seat 5'
  cross join lateral (
    select id from public.characters where category = 'animals' order by id limit 1
  ) c;

  delete from public.round_participants rp using public.rounds rd, public.players p
  where rd.room_id = v_room and rd.round_number = 3 and rp.round_id = rd.id and p.id = rp.player_id
    and ((defect = 'outside vote' and p.username = 'Seat 3')
      or (defect = 'missed rounds' and p.username in ('Seat 3','Seat 4')));

  insert into public.votes (round_id, voter_player_id, voted_player_id)
  select rd.id, voter.id, target.id
  from public.rounds rd
  join public.players voter on voter.room_id = v_room
  join public.players target on target.room_id = v_room
    and target.username = case when voter.username = 'Seat 5' then 'Seat 1' else 'Seat 5' end
  where rd.room_id = v_room
    and (case when defect = 'outside vote' and rd.round_number = 3
              then voter.username in ('Seat 1','Seat 2','Seat 3')
              when defect = 'over end' and rd.round_number = 4
              then voter.username in ('Seat 1','Seat 2')
              when defect = 'missed rounds' and rd.round_number = 3
              then voter.username in ('Seat 1','Seat 2','Seat 5')
              else true end);
end;
$$;

do $$
begin
  perform pg_temp.gc_game(11, 1, array[40,40,20,0]);
  perform pg_temp.gc_game(12, 1, array[30,30,30,10]);
  perform pg_temp.gc_game(13, 1, array[40,30,20,10]);
  perform pg_temp.gc_game(14, 1, array[30,40,20,10]);
  perform pg_temp.gc_game(15, 1, array[30,40,20,10]);
  perform pg_temp.gc_game(16, 1, array[20,20,30,40]);

  perform pg_temp.gc_game(21, 1, array[40,30,20,10], 'active');
  perform pg_temp.gc_game(22, 1, array[40,30,20,10], 'two rounds');
  perform pg_temp.gc_game(23, 1, array[40,30,20,10], 'unfinalized');
  perform pg_temp.gc_game(24, 1, array[40,30,20,10], 'outside vote');
  perform pg_temp.gc_game(25, 1, array[40,30,20,10], 'two members');
  perform pg_temp.gc_game(26, 1, array[40,30,20,10], 'late join');
  perform pg_temp.gc_game(27, 1, array[40,30,20,10], 'missed rounds');
  perform pg_temp.gc_game(28, 1, array[40,30,20,10], 'local');

  perform pg_temp.gc_game(30, 101, array[40,30,20,10], 'over end');
  perform pg_temp.gc_game(31, 102, array[40,30,20,0]);
  perform pg_temp.gc_game(32, 102, array[40,30,20,0], 'active');
  perform pg_temp.gc_game(33, 103, array[40,40,20,0]);
  perform pg_temp.gc_game(34, 103, array[40,40,20,0]);
  perform pg_temp.gc_game(35, 104, array[0,0,0,0]);
  perform pg_temp.gc_game(36, 104, array[0,0,0,0]);
end;
$$;

select is((select count(*) from public.cup_games), 0::bigint, 'gameplay fixture writes store no cup results');
select set_config('request.jwt.claim.sub', pg_temp.gc_user(1)::text, true);
select is(public.get_room_cup(pg_temp.gc_room(21)) -> 'result', 'null'::jsonb, 'an active room has no result');
select is((select count(*) from public.cup_games where room_id = pg_temp.gc_room(21)), 0::bigint,
  'an active room cannot be recorded even with three qualifying rounds');
select is(public.get_room_cup(pg_temp.gc_room(22)) -> 'result', '{"counted":false}'::jsonb, 'two rounds are insufficient');
select is(public.get_room_cup(pg_temp.gc_room(23)) -> 'result', '{"counted":false}'::jsonb, 'an unfinalized round is insufficient');
select is(public.get_room_cup(pg_temp.gc_room(24)) -> 'result', '{"counted":false}'::jsonb, 'an outside vote cannot be a third participant vote');
select is(public.get_room_cup(pg_temp.gc_room(25)) -> 'result', '{"counted":false}'::jsonb, 'two cup members are insufficient');
select is(public.get_room_cup(pg_temp.gc_room(26)) -> 'result', '{"counted":false}'::jsonb, 'members joining at the first round did not join before it');
select is(public.get_room_cup(pg_temp.gc_room(27)) -> 'result', '{"counted":false}'::jsonb, 'members who missed the third qualifying round do not count');
select is(public.get_room_cup(pg_temp.gc_room(28)) -> 'result', '{"counted":false}'::jsonb, 'shared-device rounds never count');
select is(public.get_room_cup(pg_temp.gc_room(30)) -> 'result', '{"counted":false}'::jsonb,
  'the last finalized round is over the end even though three earlier rounds qualify');

select is(public.get_room_cup(pg_temp.gc_room(11)), jsonb_build_object(
  'cup', jsonb_build_object('id', pg_temp.gc_cup(1), 'name', 'Friday'),
  'is_member', true, 'members_in_room', 4,
  'result', '{"counted":true,"points":3,"game_place":1,"total":3,"place":1}'::jsonb
), 'first Game Over response has the exact counted shape');
select is((
  select jsonb_agg(jsonb_build_array(r.place, r.points) order by m.user_id)
  from public.cup_games g join public.cup_results r on r.cup_game_id = g.id
  join public.cup_members m on m.id = r.member_id where g.room_id = pg_temp.gc_room(11)
), '[[1,3],[1,3],[3,1],[4,0]]'::jsonb, 'room ranking skips second after two firsts and counts a zero score for zero points');
update public.players set score = 90 where room_id = pg_temp.gc_room(11) and user_id = pg_temp.gc_user(3);
select is(public.get_room_cup(pg_temp.gc_room(11)) -> 'result',
  '{"counted":true,"points":3,"game_place":1,"total":3,"place":1}'::jsonb,
  'the stored Game Over result survives score changes');
select is((select count(*) from public.cup_games where room_id = pg_temp.gc_room(11)), 1::bigint,
  'repeated reads store one game');
select is((select count(*) from public.cup_results r join public.cup_games g on g.id = r.cup_game_id
  where g.room_id = pg_temp.gc_room(11)), 4::bigint, 'one result per eligible member');
select set_config('request.jwt.claim.sub', pg_temp.gc_user(5)::text, true);
select is(public.get_room_cup(pg_temp.gc_room(12)), jsonb_build_object(
  'cup', jsonb_build_object('id', pg_temp.gc_cup(1), 'name', 'Friday'),
  'is_member', false, 'members_in_room', 4, 'result', '{"counted":false}'::jsonb
), 'non-member gets a finished room summary without a cup result');
select is((select count(*) from public.cup_games where room_id = pg_temp.gc_room(12)), 0::bigint,
  'non-member Game Over does not record a game');

select set_config('request.jwt.claim.sub', pg_temp.gc_user(1)::text, true);
select set_config('gc.main_detail', public.get_cup(pg_temp.gc_cup(1))::text, true);
select is((current_setting('gc.main_detail')::jsonb - 'ends_in_seconds'), jsonb_build_object(
  'id', pg_temp.gc_cup(1), 'name', 'Friday', 'code', current_setting('gc.main_code'), 'games', 6,
  'members', (
    select jsonb_agg(jsonb_build_object(
      'id', m.id, 'display_name', expected.name, 'avatar_id', 'a03', 'frame_id', 'plain', 'is_me', expected.n = 1,
      'active', true, 'played', expected.played, 'points', expected.points,
      'place', expected.place, 'champion', false
    ) order by expected.ord)
    from (values (1,2,'Ben',6,14,1), (2,1,'Ada',6,13,2), (3,3,'Cy',6,8,3),
                 (4,4,'Dee',6,3,4), (5,6,'Player 6',0,0,null))
      expected(ord,n,name,played,points,place)
    join public.cup_members m on m.cup_id = pg_temp.gc_cup(1) and m.user_id = pg_temp.gc_user(expected.n)
  )
), 'detail backfills six games, drops the lowest of six points, and has the exact ordered standings shape');
select ok(jsonb_typeof(current_setting('gc.main_detail')::jsonb -> 'ends_in_seconds') = 'number'
  and (current_setting('gc.main_detail')::jsonb ->> 'ends_in_seconds')::integer between 1 and 172800,
  'running detail includes positive numeric seconds remaining');
select is((
  select jsonb_agg(jsonb_build_array(r.place, r.points) order by m.user_id)
  from public.cup_games g join public.cup_results r on r.cup_game_id = g.id
  join public.cup_members m on m.id = r.member_id where g.room_id = pg_temp.gc_room(12)
), '[[1,3],[1,3],[1,3],[4,0]]'::jsonb, 'three firsts all earn three points and the next player is fourth');
select is(public.get_room_cup(pg_temp.gc_room(11)) -> 'result',
  '{"counted":true,"points":3,"game_place":1,"total":13,"place":2}'::jsonb,
  'Game Over keeps stored room points and returns current cup standings');
select is((
  select jsonb_agg(jsonb_build_array(r.place, r.points) order by m.user_id)
  from public.cup_games g join public.cup_results r on r.cup_game_id = g.id
  join public.cup_members m on m.id = r.member_id where g.room_id = pg_temp.gc_room(11)
), '[[1,3],[1,3],[3,1],[4,0]]'::jsonb, 'cup sync never reranks the game after a stored player score changes');

select set_config('gc.ada_member', (select id::text from public.cup_members
  where cup_id = pg_temp.gc_cup(1) and user_id = pg_temp.gc_user(1)), true);
select is(public.leave_cup(pg_temp.gc_cup(1)), '{"status":"left"}'::jsonb, 'member with results can leave');
select throws_ok(format('select public.get_cup(%L)', pg_temp.gc_cup(1)), 'P0001', 'CUP_NOT_FOUND', 'leaving ends detail access');
select ok(not exists (
  select 1 from jsonb_array_elements(public.get_my_cups() -> 'running') j
  where j ->> 'id' = current_setting('gc.main_id')
), 'left cups are absent from the list');
select is(public.get_room_cup(pg_temp.gc_room(11)) -> 'result', '{"counted":false}'::jsonb,
  'leaving ends access to personal room results');
select is(public.join_cup(current_setting('gc.main_code')), jsonb_build_object('id', pg_temp.gc_cup(1)),
  'rejoin with code restores the cup');
select is((select id::text from public.cup_members where cup_id = pg_temp.gc_cup(1)
  and user_id = pg_temp.gc_user(1) and left_at is null), current_setting('gc.ada_member'), 'rejoin restores the same membership key');
select is(public.get_room_cup(pg_temp.gc_room(11)) -> 'result',
  '{"counted":true,"points":3,"game_place":1,"total":13,"place":2}'::jsonb, 'rejoin restores access to stored results');

-- Leaving before a room began makes the member ineligible even if three
-- other members still qualify. Rejoining cannot make that room eligible.
insert into public.cup_members (cup_id, user_id, joined_at, left_at)
select c.id, pg_temp.gc_user(n), c.created_at,
       case when n = 3 then now() - interval '5 days' end
from public.cups c cross join generate_series(2, 4) a(n) where c.id = pg_temp.gc_cup(2);
select pg_temp.gc_game(37, 2, array[40,30,20,10]);
select is(public.get_room_cup(pg_temp.gc_room(37)) -> 'result',
  '{"counted":true,"points":3,"game_place":1,"total":3,"place":1}'::jsonb,
  'a game can count with three members after a fourth left before it started');
select set_config('request.jwt.claim.sub', pg_temp.gc_user(3)::text, true);
select is(public.join_cup(pg_temp.gc_code(2)), jsonb_build_object('id', pg_temp.gc_cup(2)),
  'member can rejoin after missing an eligible game');
select is(public.get_room_cup(pg_temp.gc_room(37)), jsonb_build_object(
  'cup', jsonb_build_object('id', pg_temp.gc_cup(2), 'name', 'Cup 2'),
  'is_member', true, 'members_in_room', 4, 'result', '{"counted":false}'::jsonb
), 'a current member can get counted false in a cup game');

select set_config('request.jwt.claim.sub', pg_temp.gc_user(1)::text, true);
-- The first list read above settled cups 101–104. Assert their first
-- snapshot, then make an otherwise eligible room finish and read again.
select is(public.get_cup(pg_temp.gc_cup(101)) -> 'games', '0'::jsonb, 'over-end room is excluded at settlement');
select is(public.get_cup(pg_temp.gc_cup(101)) #> '{members,0,champion}', 'false'::jsonb, 'zero games have no champion');
select is(public.get_cup(pg_temp.gc_cup(102)) -> 'games', '1'::jsonb, 'settlement backfills the only eligible game');
select is(public.get_cup(pg_temp.gc_cup(102)) #> '{members,0,champion}', 'false'::jsonb, 'one game has no champion');
select set_config('gc.settled', (select settled_at::text from public.cups where id = pg_temp.gc_cup(102)), true);
update public.rooms set status = 'finished' where id = pg_temp.gc_room(32);
select is(public.get_room_cup(pg_temp.gc_room(32)) -> 'result', '{"counted":false}'::jsonb, 'a game becoming finished after settlement is ignored');
select is(public.get_cup(pg_temp.gc_cup(102)) -> 'games', '1'::jsonb, 'later detail reads keep the settled count');
select is((select settled_at::text from public.cups where id = pg_temp.gc_cup(102)),
  current_setting('gc.settled'), 'settling twice keeps the first timestamp');

-- A member leaving after these games started retains results and a title.
select is(public.leave_cup(pg_temp.gc_cup(103)), '{"status":"left"}'::jsonb, 'a finished cup can still be left');
select set_config('request.jwt.claim.sub', pg_temp.gc_user(2)::text, true);
select set_config('gc.shared', public.get_cup(pg_temp.gc_cup(103))::text, true);
select is((select jsonb_agg(jsonb_build_array(m -> 'display_name', m -> 'place', m -> 'points',
  m -> 'champion', m -> 'active') order by ord)
  from jsonb_array_elements(current_setting('gc.shared')::jsonb -> 'members') with ordinality j(m,ord)),
  '[["Ada",1,6,true,false],["Ben",1,6,true,true],["Cy",3,2,false,true],["Dee",4,0,false,true]]'::jsonb,
  'two games award shared positive firsts, skip second, and retain the left champion');
select is((
  select item from jsonb_array_elements(public.get_my_cups() -> 'finished') f(item)
  where item ->> 'id' = pg_temp.gc_cup(103)::text
), jsonb_build_object('id', pg_temp.gc_cup(103), 'name', 'Cup 103', 'ends_in_seconds', 0,
  'members', 3, 'games', 2, 'place', 1, 'champion', true), 'finished summary reports the caller as a shared champion');
select is(public.get_cup(pg_temp.gc_cup(104)) -> 'games', '2'::jsonb, 'all-zero games still count as games');
select ok((select bool_and(m -> 'place' = '1'::jsonb and m -> 'champion' = 'false'::jsonb)
  from jsonb_array_elements(public.get_cup(pg_temp.gc_cup(104)) -> 'members') j(m)),
  'all zero members share first without a champion');

-- Leaving stores a finished game nobody has read yet, so rejoining keeps it.
select pg_temp.gc_game(38, 2, array[40,30,20,10]);
select set_config('request.jwt.claim.sub', pg_temp.gc_user(4)::text, true);
select public.leave_cup(pg_temp.gc_cup(2));
select public.join_cup(pg_temp.gc_code(2));
select is(public.get_room_cup(pg_temp.gc_room(38)) -> 'result' -> 'counted', 'true'::jsonb,
  'a finished game survives leaving and rejoining before anyone read it');
select set_config('request.jwt.claim.sub', pg_temp.gc_user(2)::text, true);

-- The production account deletion RPC removes the player's seats and Auth
-- row. The recorded results and titles keep the membership UUID.
select set_config('gc.ben_member', (select id::text from public.cup_members
  where cup_id = pg_temp.gc_cup(103) and user_id = pg_temp.gc_user(2)), true);
select lives_ok('select public.delete_current_account()', 'existing account deletion accepts an account with cup results');
select set_config('request.jwt.claim.sub', pg_temp.gc_user(3)::text, true);
select is((
  select m from jsonb_array_elements(public.get_cup(pg_temp.gc_cup(103)) -> 'members') j(m)
  where m ->> 'id' = current_setting('gc.ben_member')
), jsonb_build_object('id', current_setting('gc.ben_member'), 'display_name', null, 'avatar_id', null, 'frame_id', 'plain',
  'is_me', false, 'active', false, 'played', 2, 'points', 6, 'place', 1, 'champion', true),
  'deleted account keeps its points and title under an anonymous member id');
select is((
  select array_agg(r.points order by r.points)
  from public.cup_games g join public.cup_results r on r.cup_game_id = g.id
  where g.room_id = pg_temp.gc_room(11)
), array[0,1,3,3], 'deleting the player account does not alter the stored room points');

delete from public.rooms where id = pg_temp.gc_room(11);
select ok(not exists (select 1 from public.cup_rooms where room_id = pg_temp.gc_room(11))
  and exists (select 1 from public.cup_games where cup_id = pg_temp.gc_cup(1) and room_id is null),
  'room deletion removes the choice and clears only the game’s room reference');
select is(public.get_cup(pg_temp.gc_cup(1)) -> 'games', '6'::jsonb, 'room deletion preserves standings and game count');

-- List ordering and cap on a separate membership. Finished cups are newest
-- by end, regardless of the order in which the rows were inserted or settled.
insert into public.cups (id, name, code, created_by, created_at, ends_at)
select pg_temp.gc_cup(n), 'Cup ' || n, pg_temp.gc_code(n), pg_temp.gc_user(16),
       window_end.ends_at - interval '14 days', window_end.ends_at
from generate_series(201, 224) a(n)
cross join lateral (select now() + (n - 223) * interval '1 day' as ends_at) window_end
order by n desc;
insert into public.cup_members (cup_id, user_id, joined_at, left_at)
select c.id, pg_temp.gc_user(16), c.created_at,
       case when a.n = 222 then c.created_at + interval '1 minute' end
from generate_series(201, 224) a(n) join public.cups c on c.id = pg_temp.gc_cup(a.n);
-- Keep the boundary cup safely in the running bucket.
update public.cups set ends_at = now() + interval '12 hours' where id = pg_temp.gc_cup(223);
select set_config('request.jwt.claim.sub', pg_temp.gc_user(16)::text, true);
select set_config('gc.list', public.get_my_cups()::text, true);
select is((select array_agg(j ->> 'id' order by ord)
  from jsonb_array_elements(current_setting('gc.list')::jsonb -> 'finished') with ordinality f(j,ord)),
  array(select pg_temp.gc_cup(n)::text from generate_series(221, 202, -1) a(n)),
  'finished list is latest first, excludes a left cup and is capped at 20');
select is((select array_agg(j ->> 'id' order by ord)
  from jsonb_array_elements(current_setting('gc.list')::jsonb -> 'running') with ordinality f(j,ord)),
  array[pg_temp.gc_cup(223)::text, pg_temp.gc_cup(224)::text], 'running list ends soonest first');
select is(current_setting('gc.list')::jsonb -> 'finished' -> 0,
  jsonb_build_object('id', pg_temp.gc_cup(221), 'name', 'Cup 221', 'ends_in_seconds', 0,
    'members', 1, 'games', 0, 'place', null, 'champion', false), 'exact finished summary shape');
select is((current_setting('gc.list')::jsonb -> 'running' -> 0) - 'ends_in_seconds',
  jsonb_build_object('id', pg_temp.gc_cup(223), 'name', 'Cup 223',
    'members', 1, 'games', 0, 'place', null, 'champion', false), 'exact running summary shape apart from time');
select ok(jsonb_typeof(current_setting('gc.list')::jsonb #> '{running,0,ends_in_seconds}') = 'number'
  and (current_setting('gc.list')::jsonb #>> '{running,0,ends_in_seconds}')::integer between 1 and 43200,
  'running summary gives positive numeric seconds remaining');
select is((select array_agg(k order by k) from jsonb_object_keys(current_setting('gc.list')::jsonb) k),
  array['finished','running'], 'list has exactly the two contract keys');

select * from finish();
rollback;
