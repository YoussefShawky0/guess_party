begin;

select plan(30);

set local timezone to 'UTC';

-- ---------------------------------------------------------------------------
-- Accounts and access
-- ---------------------------------------------------------------------------
-- 01 Alice, 02 Bob, 03 Cara (stranger), 04 Dan (outgoing), 05 Eve (incoming).
insert into auth.users (id, instance_id, aud, role, email, encrypted_password, raw_user_meta_data, created_at, updated_at)
values
  ('d7000000-0000-4000-8000-000000000001', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'fh-alice@example.test', '', '{"display_name":"Alice","avatar_id":"a07"}', now(), now()),
  ('d7000000-0000-4000-8000-000000000002', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'fh-bob@example.test', '', '{"display_name":"Bob","avatar_id":"a03"}', now(), now()),
  ('d7000000-0000-4000-8000-000000000003', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'fh-cara@example.test', '', '{}', now(), now()),
  ('d7000000-0000-4000-8000-000000000004', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'fh-dan@example.test', '', '{}', now(), now()),
  ('d7000000-0000-4000-8000-000000000005', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'fh-eve@example.test', '', '{}', now(), now());

insert into public.friendships (user_low, user_high, requested_by, status, created_at, responded_at)
values
  ('d7000000-0000-4000-8000-000000000001', 'd7000000-0000-4000-8000-000000000002', 'd7000000-0000-4000-8000-000000000001', 'accepted', '2026-12-21 00:00:00+00', '2026-12-22 00:00:00+00'),
  ('d7000000-0000-4000-8000-000000000001', 'd7000000-0000-4000-8000-000000000004', 'd7000000-0000-4000-8000-000000000001', 'pending', now(), null),
  ('d7000000-0000-4000-8000-000000000001', 'd7000000-0000-4000-8000-000000000005', 'd7000000-0000-4000-8000-000000000005', 'pending', now(), null);

select ok(not has_function_privilege('anon', 'public.get_friend_history(uuid)', 'EXECUTE'), 'anon cannot execute');
select ok(has_function_privilege('authenticated', 'public.get_friend_history(uuid)', 'EXECUTE'), 'authenticated can execute');
select ok(
  has_function_privilege('postgres', 'public.get_friend_history(uuid)', 'EXECUTE')
  and has_function_privilege('service_role', 'public.get_friend_history(uuid)', 'EXECUTE'),
  'postgres and service_role can execute'
);
select ok(
  not exists (
    select 1 from pg_catalog.pg_proc p
    cross join lateral pg_catalog.aclexplode(p.proacl) a
    where p.oid = 'public.get_friend_history(uuid)'::regprocedure and a.grantee = 0
  ),
  'public has no grant'
);
select ok(prosecdef, 'history is security definer')
from pg_catalog.pg_proc where oid = 'public.get_friend_history(uuid)'::regprocedure;
select ok('search_path=""' = any(proconfig), 'history pins an empty search_path')
from pg_catalog.pg_proc where oid = 'public.get_friend_history(uuid)'::regprocedure;
select is(provolatile::text, 's', 'history is stable')
from pg_catalog.pg_proc where oid = 'public.get_friend_history(uuid)'::regprocedure;

set local role authenticated;
select set_config('request.jwt.claims', '', true);
select set_config('request.jwt.claim.sub', '', true);
select throws_ok($$select public.get_friend_history('d7000000-0000-4000-8000-000000000002')$$,
  '28000', 'AUTH_REQUIRED', 'history requires an authenticated user');

select set_config('request.jwt.claims', '{"sub":"d7000000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'd7000000-0000-4000-8000-000000000001', true);
select throws_ok($$select public.get_friend_history(null)$$,
  '42501', 'NOT_FRIENDS', 'null is rejected');
select throws_ok($$select public.get_friend_history('d7000000-0000-4000-8000-000000000001')$$,
  '42501', 'NOT_FRIENDS', 'self is rejected');
select throws_ok($$select public.get_friend_history('d7000000-0000-4000-8000-000000000099')$$,
  '42501', 'NOT_FRIENDS', 'unknown account is rejected');
select throws_ok($$select public.get_friend_history('d7000000-0000-4000-8000-000000000003')$$,
  '42501', 'NOT_FRIENDS', 'stranger is rejected');
select throws_ok($$select public.get_friend_history('d7000000-0000-4000-8000-000000000004')$$,
  '42501', 'NOT_FRIENDS', 'outgoing pending request is rejected');
select throws_ok($$select public.get_friend_history('d7000000-0000-4000-8000-000000000005')$$,
  '42501', 'NOT_FRIENDS', 'incoming pending request is rejected');
reset role;

-- Keep the accepted pair in place so each assertion exercises the block check.
insert into public.user_blocks (blocker_id, blocked_id)
values ('d7000000-0000-4000-8000-000000000001', 'd7000000-0000-4000-8000-000000000002');
set local role authenticated;
select throws_ok($$select public.get_friend_history('d7000000-0000-4000-8000-000000000002')$$,
  '42501', 'NOT_FRIENDS', 'caller blocking the friend is rejected');
reset role;

update public.user_blocks set blocker_id = blocked_id, blocked_id = blocker_id
where blocker_id = 'd7000000-0000-4000-8000-000000000001'
  and blocked_id = 'd7000000-0000-4000-8000-000000000002';
set local role authenticated;
select throws_ok($$select public.get_friend_history('d7000000-0000-4000-8000-000000000002')$$,
  '42501', 'NOT_FRIENDS', 'friend blocking the caller is rejected');
reset role;

delete from public.user_blocks
where blocker_id = 'd7000000-0000-4000-8000-000000000002'
  and blocked_id = 'd7000000-0000-4000-8000-000000000001';

set local role authenticated;
select is(
  public.get_friend_history('d7000000-0000-4000-8000-000000000002'),
  '{
    "friend":{"user_id":"d7000000-0000-4000-8000-000000000002","display_name":"Bob","avatar_id":"a03","frame_id":"plain"},
    "games":0,"rounds":0,"comparable_games":0,"ahead_me":0,"ahead_friend":0,"level":0,
    "identified":0,"friend_imposter_rounds":0,"last_played_at":null,"recent":[]
  }'::jsonb,
  'an accepted friend with no shared games returns the exact empty shape'
);
reset role;

-- ---------------------------------------------------------------------------
-- Game fixtures (all shared games predate the friendship)
-- ---------------------------------------------------------------------------
-- 01 full game, Alice ahead of Bob but behind Cara. 02 Bob ahead. 03 tie.
-- 04 Bob missed a finalized round. 05 abandoned, one shared round. 06 older tie.
-- 07 never shared a round. 08 active. 09 local. 10 only an unfinalized round.
insert into public.rooms (id, host_id, category, max_rounds, max_players, room_code, status, game_mode)
select ('d7100000-0000-4000-8000-' || lpad(f.code, 12, '0'))::uuid,
       'd7000000-0000-4000-8000-000000000001', f.category, f.max_rounds, 4,
       f.code, 'waiting', f.game_mode
from (values
  ('986701', 'animals', 3, 'online'),
  ('986702', 'animals', 1, 'online'),
  ('986703', 'animals', 1, 'online'),
  ('986704', 'football_players', 2, 'online'),
  ('986705', 'animals', 4, 'online'),
  ('986706', 'animals', 1, 'online'),
  ('986707', 'animals', 2, 'online'),
  ('986708', 'animals', 4, 'online'),
  ('986709', 'animals', 1, 'local'),
  ('986710', 'animals', 4, 'online')
) as f(code, category, max_rounds, game_mode);

insert into public.players (room_id, user_id, username, score, is_host, is_online)
select r.id, seat.user_id, seat.username, seat.score, seat.username = 'Alice',
       r.room_code <> '986705'
from (values
  ('986701', 40, 30), ('986702', 10, 25), ('986703', null, 0),
  ('986704', 90, 10), ('986705', 5, 2), ('986706', 25, 25),
  ('986707', 40, 10), ('986708', 42, 4), ('986709', 50, 2), ('986710', 10, 3)
) as f(code, alice_score, bob_score)
join public.rooms r on r.room_code = f.code
cross join lateral (values
  ('d7000000-0000-4000-8000-000000000001'::uuid, 'Alice', f.alice_score),
  ('d7000000-0000-4000-8000-000000000002'::uuid, 'Bob', f.bob_score),
  ('d7000000-0000-4000-8000-000000000003'::uuid, 'Cara', 99)
) as seat(user_id, username, score);

-- Insert players while waiting. The first-round trigger skips finished rooms
-- and an active room whose current_round is already set.
update public.rooms
set status = case when room_code = '986708' then 'active' else 'finished' end,
    current_round = case room_code
      when '986701' then 3
      when '986704' then 2
      when '986705' then 2
      when '986707' then 2
      else 1
    end
where room_code between '986701' and '986710';

insert into public.rounds (room_id, imposter_player_id, character_id, round_number,
                           phase, phase_end_time, imposter_revealed, scores_finalized_at)
select r.id, impostor.id, chosen_character.id, f.round_number,
       case when f.finalized_at is null then 'voting' else 'results' end,
       coalesce(f.finalized_at, '2026-12-25 00:00:00+00'::timestamptz),
       f.finalized_at is not null, f.finalized_at
from (values
  ('986701', 1, 'Bob', '2026-12-15 00:00:00+00'::timestamptz),
  ('986701', 2, 'Bob', '2026-12-16 00:00:00+00'),
  ('986701', 3, null,  '2026-12-20 00:00:00+00'),
  ('986702', 1, 'Alice', '2026-12-19 00:00:00+00'),
  ('986703', 1, 'Cara',  '2026-12-18 00:00:00+00'),
  ('986704', 1, 'Cara',  '2026-12-19 00:00:00+00'),
  ('986704', 2, 'Alice', '2026-12-24 00:00:00+00'),
  ('986705', 1, 'Cara',  '2026-12-17 00:00:00+00'),
  ('986705', 2, 'Bob',   null),
  ('986706', 1, 'Cara',  '2026-12-14 00:00:00+00'),
  ('986707', 1, 'Alice', '2026-12-25 00:00:00+00'),
  ('986707', 2, 'Bob',   '2026-12-25 00:05:00+00'),
  ('986708', 1, 'Bob',   '2026-12-26 00:00:00+00'),
  ('986709', 1, 'Bob',   '2026-12-27 00:00:00+00'),
  ('986710', 1, 'Bob',   null)
) as f(code, round_number, impostor, finalized_at)
join public.rooms r on r.room_code = f.code
left join public.players impostor on impostor.room_id = r.id and impostor.username = f.impostor
cross join lateral (
  select c.id from public.characters c where c.category = r.category order by c.id limit 1
) chosen_character;

-- Round insertion snapshots players who are online (all seats in local mode).
-- Remove missed seats, and add the abandoned room's historical participants.
delete from public.round_participants rp
using public.rounds rd, public.rooms r, public.players p
where rp.round_id = rd.id and rd.room_id = r.id and rp.player_id = p.id
  and ( (r.room_code = '986704' and rd.round_number = 2 and p.username = 'Bob')
     or (r.room_code = '986707' and rd.round_number = 1 and p.username = 'Bob')
     or (r.room_code = '986707' and rd.round_number = 2 and p.username = 'Alice') );

insert into public.round_participants (round_id, player_id)
select rd.id, p.id
from public.rooms r
join public.rounds rd on rd.room_id = r.id
join public.players p on p.room_id = r.id
where r.room_code = '986705' and rd.round_number = 1;

-- Alice identifies Bob once. The other Bob round has a wrong vote by Alice
-- and a correct vote by Cara. Bob identifies Alice in their second game.
insert into public.votes (round_id, voter_player_id, voted_player_id)
select rd.id, voter.id, target.id
from (values
  ('986701', 1, 'Alice', 'Bob'),
  ('986701', 1, 'Bob', 'Cara'),
  ('986701', 1, 'Cara', 'Bob'),
  ('986701', 2, 'Alice', 'Cara'),
  ('986701', 2, 'Cara', 'Bob'),
  ('986702', 1, 'Bob', 'Alice'),
  ('986708', 1, 'Alice', 'Bob'),
  ('986709', 1, 'Alice', 'Bob')
) as f(code, round_number, voter, target)
join public.rooms r on r.room_code = f.code
join public.rounds rd on rd.room_id = r.id and rd.round_number = f.round_number
join public.players voter on voter.room_id = r.id and voter.username = f.voter
join public.players target on target.room_id = r.id and target.username = f.target;

update auth.users set raw_user_meta_data = '{"display_name":"Bobby","avatar_id":"a09"}'
where id = 'd7000000-0000-4000-8000-000000000002';

-- ---------------------------------------------------------------------------
-- Populated contract
-- ---------------------------------------------------------------------------
set local role authenticated;
select is((public.get_friend_history('d7000000-0000-4000-8000-000000000002') ->> 'games')::int,
  6, 'all six shared games count, excluding rooms without a shared round, active and local rooms');
select is((public.get_friend_history('d7000000-0000-4000-8000-000000000002') ->> 'rounds')::int,
  8, 'only shared finalized rounds count, including the null impostor round and with no multiplication');
select is((public.get_friend_history('d7000000-0000-4000-8000-000000000002') ->> 'comparable_games')::int,
  5, 'a missed finalized round prevents comparison, but unfinalized rounds do not');
select is(
  array[(h ->> 'ahead_me')::int, (h ->> 'ahead_friend')::int, (h ->> 'level')::int],
  array[2, 1, 2],
  'head-to-head tallies include abandoned and older games and ignore the third player score'
)
from (select public.get_friend_history('d7000000-0000-4000-8000-000000000002') as h) result;
select is((public.get_friend_history('d7000000-0000-4000-8000-000000000002') ->> 'identified')::int,
  1, 'only a correct vote by Alice for Bob as impostor is identified');
select is((public.get_friend_history('d7000000-0000-4000-8000-000000000002') ->> 'friend_imposter_rounds')::int,
  2, 'both Bob impostor rounds count, including when Alice voted for someone else');
select is((public.get_friend_history('d7000000-0000-4000-8000-000000000002') ->> 'last_played_at')::timestamptz,
  '2026-12-20 00:00:00+00'::timestamptz, 'last played uses the newest shared finalization, including a null impostor');
select is(
  public.get_friend_history('d7000000-0000-4000-8000-000000000002') -> 'recent',
  '[
    {"played_at":"2026-12-20T00:00:00+00:00","category":"animals","shared_rounds":3,"comparable":true,"my_score":40,"friend_score":30},
    {"played_at":"2026-12-19T00:00:00+00:00","category":"animals","shared_rounds":1,"comparable":true,"my_score":10,"friend_score":25},
    {"played_at":"2026-12-19T00:00:00+00:00","category":"football_players","shared_rounds":1,"comparable":false,"my_score":null,"friend_score":null},
    {"played_at":"2026-12-18T00:00:00+00:00","category":"animals","shared_rounds":1,"comparable":true,"my_score":0,"friend_score":0},
    {"played_at":"2026-12-17T00:00:00+00:00","category":"animals","shared_rounds":1,"comparable":true,"my_score":5,"friend_score":2}
  ]'::jsonb,
  'recent has the five newest games, ties by room ID, and null scores for the missed round game'
);
select ok(
  h - array['friend', 'games', 'rounds', 'comparable_games', 'ahead_me', 'ahead_friend',
            'level', 'identified', 'friend_imposter_rounds', 'last_played_at', 'recent'] = '{}'::jsonb
  and h::text not like '%@example.test%',
  'there are no extra fields for friend votes or email'
)
from (select public.get_friend_history('d7000000-0000-4000-8000-000000000002') as h) result;
select is(
  public.get_friend_history('d7000000-0000-4000-8000-000000000002') -> 'friend',
  '{"user_id":"d7000000-0000-4000-8000-000000000002","display_name":"Bobby","avatar_id":"a09","frame_id":"plain"}'::jsonb,
  'friend uses live name and avatar metadata and has no email key'
);

select set_config('request.jwt.claims', '{"sub":"d7000000-0000-4000-8000-000000000002","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'd7000000-0000-4000-8000-000000000002', true);
select is(
  array[(h ->> 'ahead_me')::int, (h ->> 'ahead_friend')::int, (h ->> 'level')::int],
  array[1, 2, 2],
  'Bob sees the mirrored score tallies'
)
from (select public.get_friend_history('d7000000-0000-4000-8000-000000000001') as h) result;
select is(
  array[(h ->> 'identified')::int, (h ->> 'friend_imposter_rounds')::int],
  array[1, 1],
  'Bob sees his own correct-vote tally and only the shared rounds where Alice was impostor'
)
from (select public.get_friend_history('d7000000-0000-4000-8000-000000000001') as h) result;
reset role;

select is(
  (select count(*) from public.profiles
   where user_id in ('d7000000-0000-4000-8000-000000000001', 'd7000000-0000-4000-8000-000000000002')),
  0::bigint,
  'history does not create friend profiles'
);

select * from finish();
rollback;
