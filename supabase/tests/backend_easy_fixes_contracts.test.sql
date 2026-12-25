begin;

select plan(39);

-- Fixtures (fresh be1/be2/be3/be4/be5 prefixes).
--   Room R  (online, active):  H host, P2..P5. Round X1 voting, X2 later.
--   Room R2 (online, active):  A host, B, C, D, E, I (imposter). Round Y voting.
--   Room R3 (online, waiting): G host; J joins with test names.
--   Room R4 (online, finished): K host, M1, M2 (blocks K), M3 (blocked by K).
insert into auth.users (id, instance_id, aud, role, email, encrypted_password, created_at, updated_at)
select ('be100000-0000-4000-8000-0000000000' || n)::uuid,
       '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
       'easy-' || n || '@example.test', '', now(), now()
from unnest(array['01', '02', '03', '04', '05', '11', '12', '13', '14', '15', '16',
                  '21', '22', '31', '32', '33', '34']) u(n);

insert into public.rooms (id, host_id, category, max_rounds, max_players, round_duration, current_round, room_code, status, game_mode)
values
  ('be200000-0000-4000-8000-000000000001', 'be100000-0000-4000-8000-000000000001', 'animals', 3, 6, 60, 1, '981101', 'waiting', 'online'),
  ('be200000-0000-4000-8000-000000000002', 'be100000-0000-4000-8000-000000000011', 'animals', 3, 6, 60, 1, '981102', 'waiting', 'online'),
  ('be200000-0000-4000-8000-000000000003', 'be100000-0000-4000-8000-000000000021', 'animals', 3, 6, 60, 0, '981103', 'waiting', 'online'),
  ('be200000-0000-4000-8000-000000000004', 'be100000-0000-4000-8000-000000000031', 'animals', 3, 6, 60, 1, '981104', 'waiting', 'online');

insert into public.players (id, room_id, user_id, username, is_host, is_online, created_at, last_seen_at)
values
  ('be300000-0000-4000-8000-000000000001', 'be200000-0000-4000-8000-000000000001', 'be100000-0000-4000-8000-000000000001', 'Easy Host', true, true, '2026-01-01', now()),
  ('be300000-0000-4000-8000-000000000002', 'be200000-0000-4000-8000-000000000001', 'be100000-0000-4000-8000-000000000002', 'Easy Two', false, true, '2026-01-02', '2026-01-01 00:00:00+00'),
  ('be300000-0000-4000-8000-000000000003', 'be200000-0000-4000-8000-000000000001', 'be100000-0000-4000-8000-000000000003', 'Easy Three', false, true, '2026-01-03', now()),
  ('be300000-0000-4000-8000-000000000004', 'be200000-0000-4000-8000-000000000001', 'be100000-0000-4000-8000-000000000004', 'Easy Four', false, true, '2026-01-04', now()),
  ('be300000-0000-4000-8000-000000000005', 'be200000-0000-4000-8000-000000000001', 'be100000-0000-4000-8000-000000000005', 'Easy Five', false, true, '2026-01-05', now()),
  ('be300000-0000-4000-8000-000000000011', 'be200000-0000-4000-8000-000000000002', 'be100000-0000-4000-8000-000000000011', 'Score Host', true, true, '2026-01-01', now()),
  ('be300000-0000-4000-8000-000000000012', 'be200000-0000-4000-8000-000000000002', 'be100000-0000-4000-8000-000000000012', 'Score B', false, true, '2026-01-02', now()),
  ('be300000-0000-4000-8000-000000000013', 'be200000-0000-4000-8000-000000000002', 'be100000-0000-4000-8000-000000000013', 'Score C', false, true, '2026-01-03', now()),
  ('be300000-0000-4000-8000-000000000014', 'be200000-0000-4000-8000-000000000002', 'be100000-0000-4000-8000-000000000014', 'Score D', false, true, '2026-01-04', now()),
  ('be300000-0000-4000-8000-000000000015', 'be200000-0000-4000-8000-000000000002', 'be100000-0000-4000-8000-000000000015', 'Score E', false, true, '2026-01-05', now()),
  ('be300000-0000-4000-8000-000000000016', 'be200000-0000-4000-8000-000000000002', 'be100000-0000-4000-8000-000000000016', 'Score Imposter', false, true, '2026-01-06', now()),
  ('be300000-0000-4000-8000-000000000021', 'be200000-0000-4000-8000-000000000003', 'be100000-0000-4000-8000-000000000021', 'Name Host', true, true, '2026-01-01', now()),
  ('be300000-0000-4000-8000-000000000031', 'be200000-0000-4000-8000-000000000004', 'be100000-0000-4000-8000-000000000031', 'Rematch Host', true, true, '2026-01-01', now()),
  ('be300000-0000-4000-8000-000000000032', 'be200000-0000-4000-8000-000000000004', 'be100000-0000-4000-8000-000000000032', 'Friend One', false, true, '2026-01-02', now()),
  ('be300000-0000-4000-8000-000000000033', 'be200000-0000-4000-8000-000000000004', 'be100000-0000-4000-8000-000000000033', 'Blocks Host', false, true, '2026-01-03', now()),
  ('be300000-0000-4000-8000-000000000034', 'be200000-0000-4000-8000-000000000004', 'be100000-0000-4000-8000-000000000034', 'Blocked By Host', false, true, '2026-01-04', now());

-- current_round is already 1, so activation does not create a first round.
update public.rooms set status = 'active'
where id in ('be200000-0000-4000-8000-000000000001', 'be200000-0000-4000-8000-000000000002');
update public.rooms set status = 'finished' where id = 'be200000-0000-4000-8000-000000000004';

-- Every player is online here, so every player is a participant.
insert into public.rounds (id, room_id, imposter_player_id, character_id, round_number, phase, phase_end_time)
values
  ('be400000-0000-4000-8000-000000000001', 'be200000-0000-4000-8000-000000000001', 'be300000-0000-4000-8000-000000000003', 'a5e643a0-c555-43cd-b4b0-77c0825a6f91', 1, 'voting', '2099-01-01'),
  ('be400000-0000-4000-8000-000000000003', 'be200000-0000-4000-8000-000000000002', 'be300000-0000-4000-8000-000000000016', 'a5e643a0-c555-43cd-b4b0-77c0825a6f91', 1, 'voting', '2099-01-01');

insert into public.user_blocks (blocker_id, blocked_id)
values
  ('be100000-0000-4000-8000-000000000033', 'be100000-0000-4000-8000-000000000031'),
  ('be100000-0000-4000-8000-000000000031', 'be100000-0000-4000-8000-000000000034');

-- ---------------------------------------------------------------------------
-- A. Catalog (postgres)
-- ---------------------------------------------------------------------------
select has_table('private', 'player_presence', 'heartbeat stamps live in private.player_presence');
select ok(
  not (
    has_table_privilege('anon', 'private.player_presence', 'SELECT, INSERT, UPDATE, DELETE')
    or has_table_privilege('authenticated', 'private.player_presence', 'SELECT, INSERT, UPDATE, DELETE')
  ),
  'clients cannot read or write the presence table'
);
select has_trigger('public', 'players', 'trigger_absorb_client_heartbeat', 'players absorbs pure client heartbeats');
select has_trigger('public', 'votes', 'trigger_guard_vote_phase', 'votes wait for and respect a phase change');
select has_trigger('public', 'hints', 'trigger_guard_hint_phase', 'hints wait for and respect a phase change');
select ok(
  pg_catalog.pg_get_functiondef('private.lock_round_phase(uuid)'::regprocedure) ~* 'for share',
  'the round lock is FOR SHARE: shared by voters, blocked by the FOR UPDATE of a phase change'
);
select is(
  (
    select array_agg(c.relname order by c.relname)
    from pg_publication_tables ppt
    join pg_class c on c.relname = ppt.tablename
    join pg_namespace n on n.oid = c.relnamespace
      and n.nspname = ppt.schemaname
    where ppt.pubname = 'supabase_realtime'
      and ppt.schemaname = 'public'
  ),
  array[
    'friend_room_invites', 'messages', 'players', 'room_invites', 'rooms', 'round_revisions'
  ]::name[],
  'Realtime no longer publishes characters, hints, rounds or votes'
);
select is(
  (select count(*)::bigint from pg_indexes
   where schemaname = 'public'
     and indexname in (
       'idx_hints_player', 'idx_rooms_code', 'idx_rounds_room', 'idx_votes_round',
       'idx_player_mutes_muter', 'idx_players_room', 'idx_players_online',
       'idx_messages_room_id', 'idx_messages_room_round_created_at'
     )),
  0::bigint,
  'indexes fully covered by another index are gone'
);
select is(
  (select count(*)::bigint from pg_indexes
   where schemaname = 'public'
     and indexname in (
       'idx_message_reports_reporter', 'idx_player_mutes_muter_player',
       'idx_player_mutes_muted_player', 'idx_room_invites_previous_room', 'idx_rooms_rematch_of'
     )),
  5::bigint,
  'the unindexed foreign keys now have indexes'
);
select ok(
  exists (
    select 1 from pg_catalog.pg_constraint c
    where c.conrelid = 'public.votes'::regclass and c.conname = 'votes_check'
  ),
  'votes_check still rejects self-votes in both modes'
);
select ok(
  not (
    has_function_privilege('anon', 'private.touch_player_presence(uuid)', 'EXECUTE')
    or has_function_privilege('anon', 'private.lock_round_phase(uuid)', 'EXECUTE')
    or has_function_privilege('authenticated', 'private.is_safe_display_name(text)', 'EXECUTE')
  ),
  'anon reaches no new helper and clients cannot call the name check'
);

-- ---------------------------------------------------------------------------
-- B. Heartbeats
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"be100000-0000-4000-8000-000000000002","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'be100000-0000-4000-8000-000000000002', true);
select set_config('request.jwt.claim.role', 'authenticated', true);

-- The exact UPDATE every app version sends every 25 s.
with heartbeat as (
  update public.players
  set is_online = true, last_seen_at = '2000-01-01T00:00:00Z'
  where id = 'be300000-0000-4000-8000-000000000002'
  returning 1
)
select is(count(*), 0::bigint, 'a pure heartbeat writes no players row, so Realtime has nothing to send')
from heartbeat;

-- Someone else's row is filtered by RLS before any trigger runs.
update public.players set is_online = true where id = 'be300000-0000-4000-8000-000000000003';
reset role;

select is(
  (select last_seen_at from public.players where id = 'be300000-0000-4000-8000-000000000002'),
  '2026-01-01 00:00:00+00'::timestamptz,
  'players.last_seen_at is not rewritten by a heartbeat'
);
select is(
  (select last_seen_at from private.player_presence where player_id = 'be300000-0000-4000-8000-000000000002'),
  now(),
  'the heartbeat is stored in player_presence with the server clock'
);
select is(
  (select count(*) from private.player_presence where player_id = 'be300000-0000-4000-8000-000000000003'),
  0::bigint,
  'a heartbeat aimed at another player stores nothing'
);

-- Coming back and leaving change is_online and still write players.
update public.players set is_online = false where id = 'be300000-0000-4000-8000-000000000004';
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"be100000-0000-4000-8000-000000000004","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'be100000-0000-4000-8000-000000000004', true);
select set_config('request.jwt.claim.role', 'authenticated', true);
update public.players
set is_online = true, last_seen_at = '2000-01-01T00:00:00Z'
where id = 'be300000-0000-4000-8000-000000000004';
reset role;
select is(
  (select is_online and last_seen_at = now() from public.players where id = 'be300000-0000-4000-8000-000000000004'),
  true,
  'coming back online still writes the players row with the server clock'
);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"be100000-0000-4000-8000-000000000004","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'be100000-0000-4000-8000-000000000004', true);
select set_config('request.jwt.claim.role', 'authenticated', true);
update public.players set is_online = false where id = 'be300000-0000-4000-8000-000000000004';
reset role;
select is(
  (select is_online from public.players where id = 'be300000-0000-4000-8000-000000000004'),
  false,
  'leaving still writes the players row'
);

-- ---------------------------------------------------------------------------
-- C. Stale cleanup: presence-aware, 60 s floor
-- ---------------------------------------------------------------------------
-- P2 heartbeated (presence is fresh), P3 has been silent for 5 minutes,
-- P5 for 30 seconds.
update public.players set last_seen_at = now() - interval '300 seconds'
where id in ('be300000-0000-4000-8000-000000000002', 'be300000-0000-4000-8000-000000000003');
update public.players set last_seen_at = now() - interval '30 seconds'
where id = 'be300000-0000-4000-8000-000000000005';

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"be100000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'be100000-0000-4000-8000-000000000001', true);
select set_config('request.jwt.claim.role', 'authenticated', true);
select is(
  public.mark_stale_players_offline('be200000-0000-4000-8000-000000000001', 15),
  1,
  'a 15 s window is floored to 60 s: only the player silent for 5 minutes goes offline'
);
select throws_ok(
  $$select public.mark_stale_players_offline('be200000-0000-4000-8000-000000000001'::uuid, 14)$$,
  '22023', 'INVALID_STALE_SECONDS',
  'a window under 15 s is still an input error'
);
select throws_ok(
  $$select public.mark_stale_players_offline('be200000-0000-4000-8000-000000000001'::uuid, null::integer)$$,
  '22023', 'INVALID_STALE_SECONDS',
  'a null window is an input error'
);
reset role;

select is(
  (select is_online from public.players where id = 'be300000-0000-4000-8000-000000000002'),
  true,
  'a player whose latest heartbeat is only in player_presence stays online'
);
select is(
  (select array_agg(id order by id) from public.players
   where room_id = 'be200000-0000-4000-8000-000000000001' and is_online),
  array[
    'be300000-0000-4000-8000-000000000001',
    'be300000-0000-4000-8000-000000000002',
    'be300000-0000-4000-8000-000000000005'
  ]::uuid[],
  'the player silent for 30 s stays online; the silent one and the leaver are offline'
);

update public.players set last_seen_at = now() - interval '300 seconds'
where id = 'be300000-0000-4000-8000-000000000005';
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"be100000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'be100000-0000-4000-8000-000000000001', true);
select set_config('request.jwt.claim.role', 'authenticated', true);
select is(
  public.mark_stale_players_offline(15),
  1,
  'the global overload uses the same floor and reads player_presence'
);
reset role;

-- ---------------------------------------------------------------------------
-- D. Votes and hints after a phase change
-- ---------------------------------------------------------------------------
-- A single session cannot interleave two transactions, so "the phase change
-- committed first" is staged by changing the phase before the write. The
-- write then sees the new phase exactly as a waiting writer does after the
-- FOR SHARE lock is granted.
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"be100000-0000-4000-8000-000000000002","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'be100000-0000-4000-8000-000000000002', true);
select set_config('request.jwt.claim.role', 'authenticated', true);
select lives_ok(
  $$insert into public.votes (round_id, voter_player_id, voted_player_id)
    values ('be400000-0000-4000-8000-000000000001', 'be300000-0000-4000-8000-000000000002', 'be300000-0000-4000-8000-000000000001')$$,
  'a vote during the voting phase is accepted'
);
reset role;

update public.rounds set phase = 'results' where id = 'be400000-0000-4000-8000-000000000001';

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"be100000-0000-4000-8000-000000000002","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'be100000-0000-4000-8000-000000000002', true);
select set_config('request.jwt.claim.role', 'authenticated', true);
select throws_ok(
  $$insert into public.votes (round_id, voter_player_id, voted_player_id)
    values ('be400000-0000-4000-8000-000000000001', 'be300000-0000-4000-8000-000000000002', 'be300000-0000-4000-8000-000000000003')
    on conflict (round_id, voter_player_id) do update set voted_player_id = excluded.voted_player_id$$,
  '42501', 'VOTING_PHASE_REQUIRED',
  'a vote that lands after the scores is refused with a code the app maps'
);
reset role;

-- Online now: H and P2, so they are the participants of round 2.
insert into public.rounds (id, room_id, imposter_player_id, character_id, round_number, phase, phase_end_time)
values ('be400000-0000-4000-8000-000000000002', 'be200000-0000-4000-8000-000000000001', 'be300000-0000-4000-8000-000000000001', 'a5e643a0-c555-43cd-b4b0-77c0825a6f91', 2, 'hints', '2099-01-01');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"be100000-0000-4000-8000-000000000002","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'be100000-0000-4000-8000-000000000002', true);
select set_config('request.jwt.claim.role', 'authenticated', true);
select lives_ok(
  $$insert into public.hints (round_id, player_id, content)
    values ('be400000-0000-4000-8000-000000000002', 'be300000-0000-4000-8000-000000000002', 'green leaves')$$,
  'a hint during the hints phase is accepted'
);
reset role;

update public.rounds set phase = 'voting' where id = 'be400000-0000-4000-8000-000000000002';

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"be100000-0000-4000-8000-000000000002","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'be100000-0000-4000-8000-000000000002', true);
select set_config('request.jwt.claim.role', 'authenticated', true);
select throws_ok(
  $$insert into public.hints (round_id, player_id, content)
    values ('be400000-0000-4000-8000-000000000002', 'be300000-0000-4000-8000-000000000002', 'too late')
    on conflict (round_id, player_id) do update set content = excluded.content$$,
  '42501', 'HINTS_PHASE_REQUIRED',
  'a hint that lands after voting started is refused'
);
reset role;

select lives_ok(
  $$insert into public.votes (round_id, voter_player_id, voted_player_id)
    values ('be400000-0000-4000-8000-000000000001', 'be300000-0000-4000-8000-000000000005', 'be300000-0000-4000-8000-000000000001')$$,
  'trusted server writes only take the lock'
);

-- ---------------------------------------------------------------------------
-- F. Display names
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"be100000-0000-4000-8000-000000000022","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'be100000-0000-4000-8000-000000000022', true);
select set_config('request.jwt.claim.role', 'authenticated', true);
select throws_ok(
  $$select public.join_room('981103', E'Ali‮ila')$$,
  '22023', 'INVALID_USERNAME',
  'a name with a right-to-left override is refused'
);
select throws_ok(
  $$select public.join_room('981103', E'​​')$$,
  '22023', 'INVALID_USERNAME',
  'a name made of zero-width spaces is refused'
);
select throws_ok(
  $$select public.join_room('981103', E'‌‌')$$,
  '22023', 'INVALID_USERNAME',
  'a name with nothing visible is refused'
);
select lives_ok(
  $$select public.join_room('981103', E'سارة \U0001F469‍\U0001F4BB')$$,
  'an Arabic name with an emoji that contains a zero-width joiner is accepted'
);
select throws_ok(
  $$select public.create_cup(E'Cup‮name')$$,
  'P0001', 'INVALID_CUP_NAME',
  'a cup name with a bidi override is refused'
);
reset role;

select throws_ok(
  $$insert into public.cups (name, code, created_by, created_at, ends_at)
    values (E'​​​', 'BEFXZZ22', null, now(), now() + interval '1 day')$$,
  'P0001', 'INVALID_CUP_NAME',
  'the cup name rule also holds for direct writes'
);

-- ---------------------------------------------------------------------------
-- G. Rematch invites respect blocks
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"be100000-0000-4000-8000-000000000031","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'be100000-0000-4000-8000-000000000031', true);
select set_config('request.jwt.claim.role', 'authenticated', true);
select lives_ok(
  $$select public.create_rematch('be200000-0000-4000-8000-000000000004', 'be500000-0000-4000-8000-000000000001', 'animals', 3, 4, 60, 'Rematch Host')$$,
  'the host opens a rematch'
);
reset role;
select is(
  (select array_agg(user_id order by user_id) from public.room_invites
   where room_id = 'be500000-0000-4000-8000-000000000001'),
  array['be100000-0000-4000-8000-000000000032']::uuid[],
  'the rematch skips a player who blocked the host and one the host blocked'
);

-- ---------------------------------------------------------------------------
-- E. Scoring (last: it drops votes_check inside this rolled-back transaction)
-- ---------------------------------------------------------------------------
-- B gets 3 votes, the imposter 2 (D and their own), so the imposter escapes.
insert into public.votes (round_id, voter_player_id, voted_player_id)
values
  ('be400000-0000-4000-8000-000000000003', 'be300000-0000-4000-8000-000000000011', 'be300000-0000-4000-8000-000000000012'),
  ('be400000-0000-4000-8000-000000000003', 'be300000-0000-4000-8000-000000000013', 'be300000-0000-4000-8000-000000000012'),
  ('be400000-0000-4000-8000-000000000003', 'be300000-0000-4000-8000-000000000015', 'be300000-0000-4000-8000-000000000012'),
  ('be400000-0000-4000-8000-000000000003', 'be300000-0000-4000-8000-000000000012', 'be300000-0000-4000-8000-000000000011'),
  ('be400000-0000-4000-8000-000000000003', 'be300000-0000-4000-8000-000000000014', 'be300000-0000-4000-8000-000000000016');

-- Simulate a database where a self-vote slipped in.
alter table public.votes drop constraint votes_check;
insert into public.votes (round_id, voter_player_id, voted_player_id)
values ('be400000-0000-4000-8000-000000000003', 'be300000-0000-4000-8000-000000000016', 'be300000-0000-4000-8000-000000000016');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"be100000-0000-4000-8000-000000000011","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'be100000-0000-4000-8000-000000000011', true);
select set_config('request.jwt.claim.role', 'authenticated', true);
select lives_ok(
  $$select public.finalize_voting('be400000-0000-4000-8000-000000000003', 'host_skip')$$,
  'the host finalizes a round in which the imposter voted for themself'
);
reset role;
select is(
  (select score from public.players where id = 'be300000-0000-4000-8000-000000000016'),
  20,
  'the imposter gets the escape points only, never +10 for voting for themself'
);
select is(
  (select score from public.players where id = 'be300000-0000-4000-8000-000000000014'),
  10,
  'a player who found the imposter still gets +10'
);

select * from finish();
rollback;
