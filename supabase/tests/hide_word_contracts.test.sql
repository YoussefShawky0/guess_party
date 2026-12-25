begin;

select plan(33);

-- 1. ACLs and the private history table.
select ok(
  not has_function_privilege('authenticated', 'public.get_round_for_player(uuid)', 'EXECUTE'),
  'authenticated cannot execute the unredacted v1 round RPC'
);
select ok(
  not has_function_privilege('anon', 'public.get_round_for_player(uuid)', 'EXECUTE'),
  'anon cannot execute the unredacted v1 round RPC'
);
select ok(
  has_function_privilege('authenticated', 'public.get_round_for_player_v2(uuid)', 'EXECUTE'),
  'authenticated can still execute the redacted v2 round RPC'
);
select has_table('private', 'room_used_characters', 'private word history table exists');
select ok(
  (select c.relrowsecurity
   from pg_class c
   join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'private' and c.relname = 'room_used_characters'),
  'word history table has RLS enabled'
);
select ok(
  not has_table_privilege('authenticated', 'private.room_used_characters', 'SELECT')
  and not has_table_privilege('anon', 'private.room_used_characters', 'SELECT'),
  'clients have no SELECT on the word history'
);
select ok(
  not has_function_privilege('authenticated', 'private.pick_round_character(uuid,text,uuid)', 'EXECUTE')
  and not has_function_privilege('authenticated', 'private.remember_round_character(uuid,uuid,boolean)', 'EXECUTE'),
  'clients cannot execute the word history helpers'
);

-- 2. Fixtures: a four-word and a two-word category, so selection is
--    deterministic enough to assert despite random().
insert into public.categories (key, name)
values ('hwfour', 'Hide Word Four'), ('hwtwo', 'Hide Word Two');

insert into public.characters (id, name, category, is_active)
values
  ('b7600000-0000-4000-8000-000000000001', 'Four A', 'hwfour', true),
  ('b7600000-0000-4000-8000-000000000002', 'Four B', 'hwfour', true),
  ('b7600000-0000-4000-8000-000000000003', 'Four C', 'hwfour', true),
  ('b7600000-0000-4000-8000-000000000004', 'Four D', 'hwfour', true),
  ('b7600000-0000-4000-8000-000000000005', 'Four Retired', 'hwfour', false),
  ('b7600000-0000-4000-8000-000000000011', 'Two A', 'hwtwo', true),
  ('b7600000-0000-4000-8000-000000000012', 'Two B', 'hwtwo', true);

insert into auth.users (id, instance_id, aud, role, email, encrypted_password, created_at, updated_at)
values
  ('b7100000-0000-4000-8000-000000000001', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'hw-host@example.test', '', now(), now()),
  ('b7100000-0000-4000-8000-000000000002', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'hw-two@example.test', '', now(), now()),
  ('b7100000-0000-4000-8000-000000000003', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'hw-three@example.test', '', now(), now()),
  ('b7100000-0000-4000-8000-000000000004', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'hw-four@example.test', '', now(), now());

insert into public.rooms (id, host_id, category, max_rounds, max_players, round_duration, current_round, room_code, status, game_mode)
values
  ('b7200000-0000-4000-8000-000000000001', 'b7100000-0000-4000-8000-000000000001', 'hwfour', 5, 4, 60, 0, '971001', 'waiting', 'online'),
  ('b7200000-0000-4000-8000-000000000002', 'b7100000-0000-4000-8000-000000000001', 'hwtwo', 5, 4, 60, 0, '971002', 'waiting', 'online');

insert into public.players (id, room_id, user_id, username, is_host, is_online, created_at, last_seen_at)
values
  ('b7300000-0000-4000-8000-000000000001', 'b7200000-0000-4000-8000-000000000001', 'b7100000-0000-4000-8000-000000000001', 'Host', true, true, '2026-01-01', now()),
  ('b7300000-0000-4000-8000-000000000002', 'b7200000-0000-4000-8000-000000000001', 'b7100000-0000-4000-8000-000000000002', 'Two', false, true, '2026-01-02', now()),
  ('b7300000-0000-4000-8000-000000000003', 'b7200000-0000-4000-8000-000000000001', 'b7100000-0000-4000-8000-000000000003', 'Three', false, true, '2026-01-03', now()),
  ('b7300000-0000-4000-8000-000000000004', 'b7200000-0000-4000-8000-000000000001', 'b7100000-0000-4000-8000-000000000004', 'Four', false, true, '2026-01-04', now()),
  ('b7400000-0000-4000-8000-000000000001', 'b7200000-0000-4000-8000-000000000002', 'b7100000-0000-4000-8000-000000000001', 'Host', true, true, '2026-01-01', now()),
  ('b7400000-0000-4000-8000-000000000002', 'b7200000-0000-4000-8000-000000000002', 'b7100000-0000-4000-8000-000000000002', 'Two', false, true, '2026-01-02', now()),
  ('b7400000-0000-4000-8000-000000000003', 'b7200000-0000-4000-8000-000000000002', 'b7100000-0000-4000-8000-000000000003', 'Three', false, true, '2026-01-03', now()),
  ('b7400000-0000-4000-8000-000000000004', 'b7200000-0000-4000-8000-000000000002', 'b7100000-0000-4000-8000-000000000004', 'Four', false, true, '2026-01-04', now());

-- Round facts captured as postgres; in-progress rounds are RLS-hidden from
-- players, so the authenticated sections read them from here.
create temporary table hw_ctx (
  room_id uuid,
  round_number integer,
  round_id uuid,
  character_id uuid,
  imposter_user_id uuid,
  crew_user_id uuid
) on commit drop;
grant select on hw_ctx to authenticated;

-- 3. Round 1 through start_game as the authenticated host. start_game flips
--    the room to active, so the non-definer create_first_round trigger picks
--    the word and writes the private history.
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"b7100000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'b7100000-0000-4000-8000-000000000001', true);
select set_config('request.jwt.claim.role', 'authenticated', true);
select lives_ok(
  $$select public.start_game('b7200000-0000-4000-8000-000000000001')$$,
  'host starts the game through start_game'
);
reset role;

insert into hw_ctx
select r.room_id, r.round_number, r.id, r.character_id, imp.user_id,
  (select p.user_id from public.players p
   where p.room_id = r.room_id and p.id <> r.imposter_player_id
   order by p.created_at asc, p.id asc limit 1)
from public.rounds r
join public.players imp on imp.id = r.imposter_player_id
where r.room_id = 'b7200000-0000-4000-8000-000000000001' and r.round_number = 1;

select is(
  (select used_character_ids from public.rooms where id = 'b7200000-0000-4000-8000-000000000001'),
  '[]'::jsonb,
  'rooms.used_character_ids is [] after round 1'
);
select is(
  (select array_agg(u.character_id) from private.room_used_characters u where u.room_id = 'b7200000-0000-4000-8000-000000000001'),
  array[(select character_id from hw_ctx where round_number = 1)],
  'start_game path records round 1 word in the private history'
);

-- The imposter during hints.
select set_config('request.jwt.claims', json_build_object('sub', (select imposter_user_id from hw_ctx where round_number = 1), 'role', 'authenticated')::text, true);
select set_config('request.jwt.claim.sub', (select imposter_user_id from hw_ctx where round_number = 1)::text, true);
select set_config('request.jwt.claim.role', 'authenticated', true);
set local role authenticated;
select is(
  (select s.character_id is null and s.imposter_player_id is not null and s.phase = 'hints'
   from public.get_round_for_player_v2((select round_id from hw_ctx where round_number = 1)) s),
  true,
  'imposter gets null character_id from v2 during hints'
);
select is(
  (select r.used_character_ids from public.rooms r where r.id = 'b7200000-0000-4000-8000-000000000001'),
  '[]'::jsonb,
  'imposter reads [] from rooms.used_character_ids'
);
select throws_ok(
  $$select count(*) from private.room_used_characters$$,
  '42501',
  null,
  'imposter cannot read the private word history'
);
select throws_ok(
  $$select count(*) from public.get_round_for_player((select round_id from hw_ctx where round_number = 1))$$,
  '42501',
  null,
  'imposter cannot call the unredacted v1 round RPC'
);
reset role;

-- A regular player during hints.
select set_config('request.jwt.claims', json_build_object('sub', (select crew_user_id from hw_ctx where round_number = 1), 'role', 'authenticated')::text, true);
select set_config('request.jwt.claim.sub', (select crew_user_id from hw_ctx where round_number = 1)::text, true);
set local role authenticated;
select is(
  (select s.character_id from public.get_round_for_player_v2((select round_id from hw_ctx where round_number = 1)) s),
  (select character_id from hw_ctx where round_number = 1),
  'non-imposter still gets the word from v2 during hints'
);
reset role;

-- Voting.
update public.rounds set phase = 'voting' where id = (select round_id from hw_ctx where round_number = 1);

select set_config('request.jwt.claims', json_build_object('sub', (select imposter_user_id from hw_ctx where round_number = 1), 'role', 'authenticated')::text, true);
select set_config('request.jwt.claim.sub', (select imposter_user_id from hw_ctx where round_number = 1)::text, true);
set local role authenticated;
select is(
  (select s.character_id is null and s.phase = 'voting'
   from public.get_round_for_player_v2((select round_id from hw_ctx where round_number = 1)) s),
  true,
  'imposter gets null character_id from v2 during voting'
);
reset role;

select set_config('request.jwt.claims', json_build_object('sub', (select crew_user_id from hw_ctx where round_number = 1), 'role', 'authenticated')::text, true);
select set_config('request.jwt.claim.sub', (select crew_user_id from hw_ctx where round_number = 1)::text, true);
set local role authenticated;
select is(
  (select s.character_id from public.get_round_for_player_v2((select round_id from hw_ctx where round_number = 1)) s),
  (select character_id from hw_ctx where round_number = 1),
  'non-imposter still gets the word from v2 during voting'
);
reset role;

-- 4. Rounds 2-4 of the four-word room through private.create_round_for_room.
select private.create_round_for_room('b7200000-0000-4000-8000-000000000001', 2);
insert into hw_ctx
select r.room_id, r.round_number, r.id, r.character_id, imp.user_id,
  (select p.user_id from public.players p
   where p.room_id = r.room_id and p.id <> r.imposter_player_id
   order by p.created_at asc, p.id asc limit 1)
from public.rounds r
join public.players imp on imp.id = r.imposter_player_id
where r.room_id = 'b7200000-0000-4000-8000-000000000001' and r.round_number = 2;

select is(
  (select used_character_ids from public.rooms where id = 'b7200000-0000-4000-8000-000000000001'),
  '[]'::jsonb,
  'rooms.used_character_ids is [] after round 2'
);
select isnt(
  (select character_id from hw_ctx where round_number = 2),
  (select character_id from hw_ctx where round_number = 1),
  'round 2 word differs from round 1'
);

select set_config('request.jwt.claims', json_build_object('sub', (select imposter_user_id from hw_ctx where round_number = 2), 'role', 'authenticated')::text, true);
select set_config('request.jwt.claim.sub', (select imposter_user_id from hw_ctx where round_number = 2)::text, true);
set local role authenticated;
select is(
  (select s.character_id is null
   from public.get_round_for_player_v2((select round_id from hw_ctx where round_number = 2)) s),
  true,
  'round 2 imposter gets null character_id from v2'
);
reset role;

select private.create_round_for_room('b7200000-0000-4000-8000-000000000001', 3);
select is(
  (select count(distinct r.character_id) from public.rounds r where r.room_id = 'b7200000-0000-4000-8000-000000000001'),
  3::bigint,
  'words do not repeat while two or more unused words remain'
);
select is(
  (select count(*) from private.room_used_characters u where u.room_id = 'b7200000-0000-4000-8000-000000000001'),
  3::bigint,
  'history holds the three played words'
);
select ok(
  not exists (
    select 1 from public.rounds r
    join public.characters c on c.id = r.character_id
    where r.room_id = 'b7200000-0000-4000-8000-000000000001' and c.is_active is not true
  ),
  'inactive words are never picked'
);

-- One unused word left: the history resets instead of pinning it.
select private.create_round_for_room('b7200000-0000-4000-8000-000000000001', 4);
select isnt(
  (select character_id from public.rounds where room_id = 'b7200000-0000-4000-8000-000000000001' and round_number = 4),
  (select character_id from public.rounds where room_id = 'b7200000-0000-4000-8000-000000000001' and round_number = 3),
  'reset never repeats the previous word (four words)'
);
select is(
  (select array_agg(u.character_id) from private.room_used_characters u where u.room_id = 'b7200000-0000-4000-8000-000000000001'),
  array[(select character_id from public.rounds where room_id = 'b7200000-0000-4000-8000-000000000001' and round_number = 4)],
  'after a reset the history holds just the new word'
);
select is(
  (select used_character_ids from public.rooms where id = 'b7200000-0000-4000-8000-000000000001'),
  '[]'::jsonb,
  'rooms.used_character_ids stays [] after a reset'
);

-- 5. Two-word room activated directly by service_role (dashboard/edge
--    function path): the trigger runs as service_role, not a definer.
set local role service_role;
select lives_ok(
  $$update public.rooms set status = 'active' where id = 'b7200000-0000-4000-8000-000000000002'$$,
  'service_role can activate a room and create round 1 through the trigger'
);
reset role;
select is(
  (select array_agg(u.character_id) from private.room_used_characters u where u.room_id = 'b7200000-0000-4000-8000-000000000002'),
  array[(select character_id from public.rounds where room_id = 'b7200000-0000-4000-8000-000000000002' and round_number = 1)],
  'service_role trigger path records round 1 word'
);

-- With two words every later round has one unused word, so each one resets
-- and must alternate.
select private.create_round_for_room('b7200000-0000-4000-8000-000000000002', 2);
select private.create_round_for_room('b7200000-0000-4000-8000-000000000002', 3);
select isnt(
  (select character_id from public.rounds where room_id = 'b7200000-0000-4000-8000-000000000002' and round_number = 2),
  (select character_id from public.rounds where room_id = 'b7200000-0000-4000-8000-000000000002' and round_number = 1),
  'reset never repeats the previous word (two words, round 2)'
);
select isnt(
  (select character_id from public.rounds where room_id = 'b7200000-0000-4000-8000-000000000002' and round_number = 3),
  (select character_id from public.rounds where room_id = 'b7200000-0000-4000-8000-000000000002' and round_number = 2),
  'reset never repeats the previous word (two words, round 3)'
);
select is(
  (select array_agg(u.character_id) from private.room_used_characters u where u.room_id = 'b7200000-0000-4000-8000-000000000002'),
  array[(select character_id from public.rounds where room_id = 'b7200000-0000-4000-8000-000000000002' and round_number = 3)],
  'two-word history holds just the latest word'
);
select is(
  (select used_character_ids from public.rooms where id = 'b7200000-0000-4000-8000-000000000002'),
  '[]'::jsonb,
  'two-word room keeps rooms.used_character_ids at []'
);

-- 6. Deleting a room or a word cleans the history.
delete from public.rooms where id = 'b7200000-0000-4000-8000-000000000002';
select is(
  (select count(*) from private.room_used_characters u where u.room_id = 'b7200000-0000-4000-8000-000000000002'),
  0::bigint,
  'history rows cascade with the room'
);

select * from finish();
rollback;
