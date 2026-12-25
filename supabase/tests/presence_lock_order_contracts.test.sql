begin;

select plan(19);

-- Advisory locks taken with pg_advisory_xact_lock last until this test's
-- transaction ends, so the order of the sections matters: nothing before
-- section C may lock rooms c9200000-...-01..04. Fixture rooms are created with
-- current_round = 1 so activation does not run create_first_round (which
-- takes the room lock).

insert into auth.users (id, instance_id, aud, role, email, encrypted_password, created_at, updated_at)
values
  ('c9100000-0000-4000-8000-000000000001', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'plo-one@example.test', '', now(), now()),
  ('c9100000-0000-4000-8000-000000000002', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'plo-two@example.test', '', now(), now()),
  ('c9100000-0000-4000-8000-000000000003', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'plo-three@example.test', '', now(), now()),
  ('c9100000-0000-4000-8000-000000000004', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'plo-four@example.test', '', now(), now()),
  ('c9100000-0000-4000-8000-000000000005', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'plo-five@example.test', '', now(), now()),
  ('c9100000-0000-4000-8000-000000000006', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'plo-six@example.test', '', now(), now());

-- 01 waiting (One, Two), 02 active (One, Two), 03 finished (One),
-- 04 waiting without One, 05 the point-2 room (Three hosts Four, Five, Six).
insert into public.rooms (id, host_id, category, max_rounds, max_players, round_duration, current_round, room_code, status, game_mode)
values
  ('c9200000-0000-4000-8000-000000000001', 'c9100000-0000-4000-8000-000000000001', 'animals', 3, 6, 60, 1, '987901', 'waiting', 'online'),
  ('c9200000-0000-4000-8000-000000000002', 'c9100000-0000-4000-8000-000000000002', 'animals', 3, 6, 60, 1, '987902', 'waiting', 'online'),
  ('c9200000-0000-4000-8000-000000000003', 'c9100000-0000-4000-8000-000000000001', 'animals', 3, 6, 60, 1, '987903', 'waiting', 'online'),
  ('c9200000-0000-4000-8000-000000000004', 'c9100000-0000-4000-8000-000000000002', 'animals', 3, 6, 60, 1, '987904', 'waiting', 'online'),
  ('c9200000-0000-4000-8000-000000000005', 'c9100000-0000-4000-8000-000000000003', 'animals', 3, 6, 60, 1, '987905', 'waiting', 'online');

insert into public.players (id, room_id, user_id, username, is_host, is_online, created_at, last_seen_at)
values
  ('c9300000-0000-4000-8000-000000000011', 'c9200000-0000-4000-8000-000000000001', 'c9100000-0000-4000-8000-000000000001', 'Lock One', true, true, '2026-01-01', now()),
  ('c9300000-0000-4000-8000-000000000012', 'c9200000-0000-4000-8000-000000000001', 'c9100000-0000-4000-8000-000000000002', 'Lock Two', false, true, '2026-01-02', now()),
  ('c9300000-0000-4000-8000-000000000021', 'c9200000-0000-4000-8000-000000000002', 'c9100000-0000-4000-8000-000000000001', 'Lock One', false, true, '2026-01-02', now()),
  ('c9300000-0000-4000-8000-000000000022', 'c9200000-0000-4000-8000-000000000002', 'c9100000-0000-4000-8000-000000000002', 'Lock Two', true, true, '2026-01-01', now()),
  ('c9300000-0000-4000-8000-000000000031', 'c9200000-0000-4000-8000-000000000003', 'c9100000-0000-4000-8000-000000000001', 'Lock One', true, true, '2026-01-01', now()),
  ('c9300000-0000-4000-8000-000000000041', 'c9200000-0000-4000-8000-000000000004', 'c9100000-0000-4000-8000-000000000002', 'Lock Two', true, true, '2026-01-01', now()),
  ('c9300000-0000-4000-8000-000000000053', 'c9200000-0000-4000-8000-000000000005', 'c9100000-0000-4000-8000-000000000003', 'End Host', true, true, '2026-01-01', now()),
  ('c9300000-0000-4000-8000-000000000054', 'c9200000-0000-4000-8000-000000000005', 'c9100000-0000-4000-8000-000000000004', 'End Four', false, true, '2026-01-02', now()),
  ('c9300000-0000-4000-8000-000000000055', 'c9200000-0000-4000-8000-000000000005', 'c9100000-0000-4000-8000-000000000005', 'End Five', false, true, '2026-01-03', now()),
  ('c9300000-0000-4000-8000-000000000056', 'c9200000-0000-4000-8000-000000000005', 'c9100000-0000-4000-8000-000000000006', 'End Six', false, true, '2026-01-04', now());

update public.rooms set status = 'active'
where id in ('c9200000-0000-4000-8000-000000000002', 'c9200000-0000-4000-8000-000000000005');
update public.rooms set status = 'finished' where id = 'c9200000-0000-4000-8000-000000000003';

-- Room 05: round 1 still voting, round 2 already scored. Every player is
-- online, so every player is a participant.
insert into public.rounds (id, room_id, imposter_player_id, character_id, round_number, phase, phase_end_time, imposter_revealed, scores_finalized_at)
values
  ('c9400000-0000-4000-8000-000000000001', 'c9200000-0000-4000-8000-000000000005', 'c9300000-0000-4000-8000-000000000056', (select id from public.characters limit 1), 1, 'voting', '2099-01-01', false, null),
  ('c9400000-0000-4000-8000-000000000002', 'c9200000-0000-4000-8000-000000000005', 'c9300000-0000-4000-8000-000000000056', (select id from public.characters limit 1), 2, 'results', now(), true, now());

-- True when this backend holds private.lock_room's advisory lock for the room.
-- A bigint key shows its high half in classid and its low half in objid.
create function pg_temp.plo_room_locked(p_room uuid) returns boolean
language sql as $$
  select exists (
    select 1
    from pg_catalog.pg_locks l
    where l.locktype = 'advisory'
      and l.pid = pg_catalog.pg_backend_pid()
      and l.granted
      and l.objsubid = 1
      and l.classid::text::bigint = ((pg_catalog.hashtextextended(p_room::text, 0) >> 32) & 4294967295)
      and l.objid::text::bigint = (pg_catalog.hashtextextended(p_room::text, 0) & 4294967295)
  )
$$;

-- ---------------------------------------------------------------------------
-- A. Catalog
-- ---------------------------------------------------------------------------
select has_trigger('public', 'players', 'trigger_lock_rooms_before_presence', 'players locks rooms before presence updates');
-- tgtype: BEFORE (2) + UPDATE (16), ROW bit (1) clear = FOR EACH STATEMENT.
select is(
  (select t.tgtype::integer from pg_catalog.pg_trigger t
   where t.tgrelid = 'public.players'::regclass and t.tgname = 'trigger_lock_rooms_before_presence'),
  18,
  'the room lock trigger is BEFORE UPDATE FOR EACH STATEMENT'
);
select is(
  (select array_agg(a.attname::text order by a.attnum)
   from pg_catalog.pg_trigger t
   join pg_catalog.pg_attribute a on a.attrelid = t.tgrelid and a.attnum = any (t.tgattr::int2[])
   where t.tgrelid = 'public.players'::regclass and t.tgname = 'trigger_lock_rooms_before_presence'),
  array['is_online'],
  'the room lock trigger fires only for UPDATE OF is_online'
);
select ok(
  (select bool_and(case p.proname
                     when 'lock_rooms_before_client_presence' then not p.prosecdef
                     else p.prosecdef
                   end)
          and count(*) = 3
   from pg_catalog.pg_proc p
   where p.pronamespace = 'private'::regnamespace
     and p.proname in ('lock_rooms_before_client_presence', 'lock_caller_rooms', 'lock_user_rooms')),
  'the trigger function is invoker and the lock helpers are definer'
);
select ok(
  not (
    has_function_privilege('anon', 'private.lock_user_rooms(uuid)', 'EXECUTE')
    or has_function_privilege('authenticated', 'private.lock_user_rooms(uuid)', 'EXECUTE')
    or has_function_privilege('service_role', 'private.lock_user_rooms(uuid)', 'EXECUTE')
    or has_function_privilege('anon', 'private.lock_caller_rooms()', 'EXECUTE')
  ),
  'clients cannot lock another user''s rooms'
);

-- ---------------------------------------------------------------------------
-- B. Trusted roles take no room lock (same value: no reconcile either)
-- ---------------------------------------------------------------------------
update public.players set is_online = true, last_seen_at = now()
where room_id = 'c9200000-0000-4000-8000-000000000001' and user_id = 'c9100000-0000-4000-8000-000000000001';
select ok(
  not pg_temp.plo_room_locked('c9200000-0000-4000-8000-000000000001')
  and not pg_temp.plo_room_locked('c9200000-0000-4000-8000-000000000002'),
  'a postgres presence update takes no room lock'
);

set local role service_role;
update public.players set is_online = true, last_seen_at = now()
where room_id = 'c9200000-0000-4000-8000-000000000001' and user_id = 'c9100000-0000-4000-8000-000000000001';
reset role;
select ok(
  not pg_temp.plo_room_locked('c9200000-0000-4000-8000-000000000001')
  and not pg_temp.plo_room_locked('c9200000-0000-4000-8000-000000000002'),
  'a service_role presence update takes no room lock'
);

-- ---------------------------------------------------------------------------
-- C. A client heartbeat locks the caller's unfinished rooms first
-- ---------------------------------------------------------------------------
-- The app's exact statement shape: both columns, filtered by room and user.
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"c9100000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'c9100000-0000-4000-8000-000000000001', true);
update public.players set is_online = true, last_seen_at = now()
where room_id = 'c9200000-0000-4000-8000-000000000001' and user_id = 'c9100000-0000-4000-8000-000000000001';
reset role;

select ok(pg_temp.plo_room_locked('c9200000-0000-4000-8000-000000000001'), 'a client heartbeat locks its own waiting room');
select ok(pg_temp.plo_room_locked('c9200000-0000-4000-8000-000000000002'), 'it also locks the caller''s other unfinished room');
select ok(not pg_temp.plo_room_locked('c9200000-0000-4000-8000-000000000003'), 'it does not lock the caller''s finished room');
select ok(not pg_temp.plo_room_locked('c9200000-0000-4000-8000-000000000004'), 'it does not lock a room the caller is not in');
select ok(
  exists (select 1 from private.player_presence pp where pp.player_id = 'c9300000-0000-4000-8000-000000000011'),
  'the heartbeat itself is still absorbed into player_presence'
);

-- A real presence change runs capacity and reconcile under the same locks.
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"c9100000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'c9100000-0000-4000-8000-000000000001', true);
select lives_ok(
  $$update public.players set is_online = false, last_seen_at = now()
    where room_id = 'c9200000-0000-4000-8000-000000000002' and user_id = 'c9100000-0000-4000-8000-000000000001'$$,
  'a client can still leave an active room'
);
reset role;
select is(
  (select is_online from public.players where id = 'c9300000-0000-4000-8000-000000000021'),
  false,
  'the leave is applied'
);

-- ---------------------------------------------------------------------------
-- D. Nothing changes the game after it ended
-- ---------------------------------------------------------------------------
update public.rooms set status = 'finished' where id = 'c9200000-0000-4000-8000-000000000005';

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"c9100000-0000-4000-8000-000000000004","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'c9100000-0000-4000-8000-000000000004', true);
select throws_ok(
  $$insert into public.votes (round_id, voter_player_id, voted_player_id)
    values ('c9400000-0000-4000-8000-000000000001', 'c9300000-0000-4000-8000-000000000054', 'c9300000-0000-4000-8000-000000000056')$$,
  'P0001', 'ROOM_FINISHED', 'a vote in a finished room is refused'
);
-- The round is in voting, so without the room check this would be HINTS_PHASE_REQUIRED.
select throws_ok(
  $$insert into public.hints (round_id, player_id, content)
    values ('c9400000-0000-4000-8000-000000000001', 'c9300000-0000-4000-8000-000000000054', 'too late')$$,
  'P0001', 'ROOM_FINISHED', 'a hint in a finished room is refused before the phase check'
);

select set_config('request.jwt.claims', '{"sub":"c9100000-0000-4000-8000-000000000003","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'c9100000-0000-4000-8000-000000000003', true);
select throws_ok(
  $$select public.finalize_voting('c9400000-0000-4000-8000-000000000001', 'host_skip')$$,
  'P0001', 'ROOM_FINISHED', 'the host cannot score a round after the game ended'
);
select is(
  public.finalize_voting('c9400000-0000-4000-8000-000000000002', 'timer') ->> 'already_finalized',
  'true',
  'an already scored round still answers already_finalized'
);
reset role;

-- Trusted writers (fixtures, maintenance) are not refused.
select lives_ok(
  $$insert into public.votes (round_id, voter_player_id, voted_player_id)
    values ('c9400000-0000-4000-8000-000000000001', 'c9300000-0000-4000-8000-000000000055', 'c9300000-0000-4000-8000-000000000056')$$,
  'postgres can still write a vote into a finished room'
);

select * from finish();
rollback;
