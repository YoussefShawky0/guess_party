begin;

select plan(70);

-- 20270101000000_join_limits_and_stop_votes.sql. One session cannot race, so
-- the lock order is pinned by the order of statements in the function bodies;
-- the stress harness checks the HTTP answers and parallel calls.

insert into auth.users (id, instance_id, aud, role, email, encrypted_password, created_at, updated_at)
select ('a7100000-0000-4000-8000-0000000000' || n)::uuid,
       '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
       'jl-' || n || '@example.test', '', now(), now()
from unnest(array['01', '02', '03', '04', '05', '06', '07', '08']) u(n);

-- W waiting online, P finished online (rematch source), O1 active online,
-- O2 finished online without rounds, L1-L3 Shared-Device rooms.
insert into public.rooms (id, host_id, category, max_rounds, max_players, round_duration, current_round, room_code, status, game_mode)
values
  ('a7200000-0000-4000-8000-000000000001', 'a7100000-0000-4000-8000-000000000001', 'animals', 3, 10, 60, 1, '976001', 'waiting', 'online'),
  ('a7200000-0000-4000-8000-000000000002', 'a7100000-0000-4000-8000-000000000001', 'animals', 3, 10, 60, 1, '976002', 'waiting', 'online'),
  ('a7200000-0000-4000-8000-000000000004', 'a7100000-0000-4000-8000-000000000001', 'animals', 3, 10, 60, 1, '976004', 'waiting', 'online'),
  ('a7200000-0000-4000-8000-000000000005', 'a7100000-0000-4000-8000-000000000007', 'animals', 3, 10, 60, 1, '976005', 'waiting', 'online'),
  ('a7200000-0000-4000-8000-000000000011', 'a7100000-0000-4000-8000-000000000007', 'animals', 3, 6, 60, 1, '976011', 'waiting', 'local'),
  ('a7200000-0000-4000-8000-000000000012', 'a7100000-0000-4000-8000-000000000007', 'animals', 3, 6, 60, 1, '976012', 'waiting', 'local'),
  ('a7200000-0000-4000-8000-000000000013', 'a7100000-0000-4000-8000-000000000007', 'animals', 3, 6, 60, 1, '976013', 'waiting', 'local');

insert into public.players (id, room_id, user_id, username, score, is_host, is_online, created_at)
values
  ('a7300000-0000-4000-8000-000000000101', 'a7200000-0000-4000-8000-000000000001', 'a7100000-0000-4000-8000-000000000001', 'Wait Host', 0, true, true, '2026-01-01'),
  ('a7300000-0000-4000-8000-000000000401', 'a7200000-0000-4000-8000-000000000004', 'a7100000-0000-4000-8000-000000000001', 'Chat One', 0, true, true, '2026-01-01'),
  ('a7300000-0000-4000-8000-000000000403', 'a7200000-0000-4000-8000-000000000004', 'a7100000-0000-4000-8000-000000000003', 'Chat Three', 0, false, true, '2026-01-02'),
  ('a7300000-0000-4000-8000-000000000406', 'a7200000-0000-4000-8000-000000000004', 'a7100000-0000-4000-8000-000000000006', 'Chat Six', 0, false, true, '2026-01-03'),
  ('a7300000-0000-4000-8000-000000000408', 'a7200000-0000-4000-8000-000000000004', 'a7100000-0000-4000-8000-000000000008', 'Chat Eight', 0, false, true, '2026-01-04'),
  ('a7300000-0000-4000-8000-000000000507', 'a7200000-0000-4000-8000-000000000005', 'a7100000-0000-4000-8000-000000000007', 'Top Seven', 50, true, true, '2026-01-01'),
  ('a7300000-0000-4000-8000-000000000503', 'a7200000-0000-4000-8000-000000000005', 'a7100000-0000-4000-8000-000000000003', 'Low Three', 0, false, true, '2026-01-02');

insert into public.players (id, room_id, user_id, username, score, is_host, is_online, created_at)
select ('a7300000-0000-4000-8000-00000000' || r.n || s.n)::uuid,
       ('a7200000-0000-4000-8000-0000000000' || r.n)::uuid,
       case when s.n = '01' then 'a7100000-0000-4000-8000-000000000007'::uuid
            else ('a7900000-0000-4000-8000-00000000' || r.n || s.n)::uuid end,
       'Seat ' || s.n, 0, s.n = '01', true, ('2026-01-0' || right(s.n, 1))::timestamptz
from unnest(array['11', '12', '13']) r(n)
cross join unnest(array['01', '02', '03', '04']) s(n);

update public.rooms set status = 'active'
where id in ('a7200000-0000-4000-8000-000000000004', 'a7200000-0000-4000-8000-000000000011',
             'a7200000-0000-4000-8000-000000000012', 'a7200000-0000-4000-8000-000000000013');
update public.rooms set status = 'finished'
where id in ('a7200000-0000-4000-8000-000000000002', 'a7200000-0000-4000-8000-000000000005');

-- Participants are captured on insert: every Online player is online, and
-- every Shared-Device seat takes part. Seat 04 is the imposter of each local
-- round.
insert into public.rounds (id, room_id, imposter_player_id, character_id, round_number, phase, phase_end_time)
values
  ('a7400000-0000-4000-8000-000000000004', 'a7200000-0000-4000-8000-000000000004', 'a7300000-0000-4000-8000-000000000408', (select id from public.characters limit 1), 1, 'hints', '2099-01-01'),
  ('a7400000-0000-4000-8000-000000000011', 'a7200000-0000-4000-8000-000000000011', 'a7300000-0000-4000-8000-000000001104', (select id from public.characters limit 1), 1, 'voting', '2099-01-01'),
  ('a7400000-0000-4000-8000-000000000012', 'a7200000-0000-4000-8000-000000000012', 'a7300000-0000-4000-8000-000000001204', (select id from public.characters limit 1), 1, 'voting', '2099-01-01'),
  ('a7400000-0000-4000-8000-000000000013', 'a7200000-0000-4000-8000-000000000013', 'a7300000-0000-4000-8000-000000001304', (select id from public.characters limit 1), 1, 'hints', '2099-01-01');

-- L1: two of four votes. L2: every vote, three on the imposter.
insert into public.votes (round_id, voter_player_id, voted_player_id)
values
  ('a7400000-0000-4000-8000-000000000011', 'a7300000-0000-4000-8000-000000001101', 'a7300000-0000-4000-8000-000000001104'),
  ('a7400000-0000-4000-8000-000000000011', 'a7300000-0000-4000-8000-000000001102', 'a7300000-0000-4000-8000-000000001104'),
  ('a7400000-0000-4000-8000-000000000012', 'a7300000-0000-4000-8000-000000001201', 'a7300000-0000-4000-8000-000000001204'),
  ('a7400000-0000-4000-8000-000000000012', 'a7300000-0000-4000-8000-000000001202', 'a7300000-0000-4000-8000-000000001204'),
  ('a7400000-0000-4000-8000-000000000012', 'a7300000-0000-4000-8000-000000001203', 'a7300000-0000-4000-8000-000000001204'),
  ('a7400000-0000-4000-8000-000000000012', 'a7300000-0000-4000-8000-000000001204', 'a7300000-0000-4000-8000-000000001201');

-- Invites into W: a friend invite for Four, a rematch invite for Five, and a
-- rematch invite for Five into the Shared-Device room L1 (its code is never
-- found by the Online join).
insert into public.friendships (user_low, user_high, requested_by, status, responded_at)
values ('a7100000-0000-4000-8000-000000000001', 'a7100000-0000-4000-8000-000000000004', 'a7100000-0000-4000-8000-000000000001', 'accepted', now());
insert into public.friend_room_invites (id, room_id, inviter_id, invitee_id)
values ('a7500000-0000-4000-8000-000000000001', 'a7200000-0000-4000-8000-000000000001', 'a7100000-0000-4000-8000-000000000001', 'a7100000-0000-4000-8000-000000000004');
insert into public.room_invites (room_id, previous_room_id, user_id, username)
values
  ('a7200000-0000-4000-8000-000000000001', 'a7200000-0000-4000-8000-000000000002', 'a7100000-0000-4000-8000-000000000005', 'Rematch Five'),
  ('a7200000-0000-4000-8000-000000000011', 'a7200000-0000-4000-8000-000000000002', 'a7100000-0000-4000-8000-000000000005', 'Rematch Five');

-- ---------------------------------------------------------------------------
-- A. Catalog
-- ---------------------------------------------------------------------------
select has_table('private', 'code_attempts', 'wrong-code counts live in private.code_attempts');
select ok(
  (select c.relrowsecurity from pg_catalog.pg_class c where c.oid = 'private.code_attempts'::regclass),
  'code_attempts has RLS on'
);
select ok(
  not (
    has_table_privilege('anon', 'private.code_attempts', 'SELECT, INSERT, UPDATE, DELETE')
    or has_table_privilege('authenticated', 'private.code_attempts', 'SELECT, INSERT, UPDATE, DELETE')
    or has_table_privilege('service_role', 'private.code_attempts', 'SELECT, INSERT, UPDATE, DELETE')
  ),
  'no client role can touch code_attempts'
);
select ok(
  not exists (
    select 1
    from unnest(array['private.claim_code_attempt(uuid)', 'private.code_miss(uuid)',
                      'private.join_room_core(text,text,text)', 'private.find_joinable_room_core(text)',
                      'private.has_visible_text(text)']) f(sig)
    cross join unnest(array['anon', 'authenticated', 'service_role']) r(role_name)
    where has_function_privilege(r.role_name, f.sig, 'EXECUTE')
  ),
  'the new private helpers are postgres-only'
);
select ok(
  has_function_privilege('authenticated', 'public.join_room(text,text,text)', 'EXECUTE')
  and has_function_privilege('service_role', 'public.join_room(text,text,text)', 'EXECUTE')
  and has_function_privilege('authenticated', 'public.find_joinable_room(text)', 'EXECUTE')
  and has_function_privilege('service_role', 'public.find_joinable_room(text)', 'EXECUTE')
  and not has_function_privilege('anon', 'public.join_room(text,text,text)', 'EXECUTE')
  and not has_function_privilege('anon', 'public.find_joinable_room(text)', 'EXECUTE'),
  'the join RPCs keep their grants'
);
select is(
  (select p.provolatile::text from pg_catalog.pg_proc p where p.oid = 'public.find_joinable_room(text)'::regprocedure),
  'v',
  'find_joinable_room is volatile (a miss is written)'
);
select ok(
  (select bool_and(p.prosecdef and 'search_path=""' = any(p.proconfig)) and count(*) = 7
   from pg_catalog.pg_proc p
   where p.oid in ('public.join_room(text,text,text)'::regprocedure, 'public.find_joinable_room(text)'::regprocedure,
                   'private.claim_code_attempt(uuid)'::regprocedure, 'private.code_miss(uuid)'::regprocedure,
                   'private.join_room_core(text,text,text)'::regprocedure, 'private.find_joinable_room_core(text)'::regprocedure,
                   'public.delete_current_account()'::regprocedure)),
  'join routines and account deletion are definer with an empty search_path'
);
select ok(
  (select bool_and(strpos(lower(p.prosrc), 'private.claim_code_attempt') > 0
                   and strpos(lower(p.prosrc), 'private.claim_code_attempt') < strpos(lower(p.prosrc), '_core('))
   from pg_catalog.pg_proc p
   where p.oid in ('public.join_room(text,text,text)'::regprocedure, 'public.find_joinable_room(text)'::regprocedure)),
  'both join RPCs take the attempts row before the core takes the room lock'
);
select ok(
  (select bool_and(strpos(lower(p.prosrc), 'private.join_room_core(') > 0
                   and strpos(lower(p.prosrc), 'public.join_room(') = 0
                   and strpos(lower(p.prosrc), 'claim_code_attempt') = 0)
   from pg_catalog.pg_proc p
   where p.oid in ('public.respond_rematch_invite(uuid,boolean)'::regprocedure,
                   'public.respond_friend_room_invite(uuid,boolean)'::regprocedure)),
  'invite accepts call the join core, not the limited RPC'
);

-- ---------------------------------------------------------------------------
-- B. Misses are counted and limited
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a7100000-0000-4000-8000-000000000002","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'a7100000-0000-4000-8000-000000000002', true);
select set_config('request.jwt.claim.role', 'authenticated', true);

select is(
  public.join_room('000000', 'Guess Two'),
  '{"code":"P0002","message":"ROOM_NOT_FOUND","details":null,"hint":null}'::jsonb,
  'a miss answers with the body PostgREST sends for P0002'
);
select is(current_setting('response.status', true), '500', 'and with the same HTTP status (500)');
select is(
  public.find_joinable_room(' 000001 ') ->> 'message',
  'ROOM_NOT_FOUND',
  'find_joinable_room answers a miss the same way'
);
select public.join_room(lpad(n::text, 6, '0'), 'Guess Two') from generate_series(2, 5) n;
select public.find_joinable_room(lpad(n::text, 6, '0')) from generate_series(6, 8) n;
reset role;
select is(
  (select misses from private.code_attempts where user_id = 'a7100000-0000-4000-8000-000000000002'),
  9,
  'nine misses are counted across both RPCs'
);

set local role authenticated;
select is(
  public.join_room('976001', 'Guess Two') -> 'room' ->> 'id',
  'a7200000-0000-4000-8000-000000000001',
  'the right code still joins after nine misses'
);
select is(
  public.find_joinable_room('976001') -> 'room' ->> 'id',
  'a7200000-0000-4000-8000-000000000001',
  'and is still found'
);
reset role;
select is(
  (select misses from private.code_attempts where user_id = 'a7100000-0000-4000-8000-000000000002'),
  9,
  'hits neither count nor reset'
);

set local role authenticated;
select is(public.join_room('000009', 'Guess Two') ->> 'code', 'P0002', 'the tenth miss is still answered');
select throws_ok(
  $$select public.join_room('000010', 'Guess Two')$$,
  'PT429', 'TOO_MANY_ATTEMPTS', 'the eleventh call is refused'
);
select throws_ok(
  $$select public.join_room('976001', 'Guess Two')$$,
  'PT429', 'TOO_MANY_ATTEMPTS', 'the right code is refused too while limited'
);
select throws_ok(
  $$select public.find_joinable_room('976001')$$,
  'PT429', 'TOO_MANY_ATTEMPTS', 'find_joinable_room shares the limit'
);
reset role;
select is(
  (select misses from private.code_attempts where user_id = 'a7100000-0000-4000-8000-000000000002'),
  10,
  'refused calls are not counted'
);

-- Another user: not limited; other errors raise as before and do not count.
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a7100000-0000-4000-8000-000000000003","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'a7100000-0000-4000-8000-000000000003', true);
select is(public.join_room('000000', 'Other Three') ->> 'message', 'ROOM_NOT_FOUND', 'another user is not limited');
select throws_ok(
  $$select public.join_room('976001', 'x')$$,
  '22023', 'INVALID_USERNAME', 'other errors still raise'
);
select throws_ok(
  $$select public.join_room('976004', 'Other Three')$$,
  'P0001', 'ROOM_ALREADY_STARTED', 'a started room still raises'
);
select throws_ok(
  $$select public.find_joinable_room('976004')$$,
  'P0001', 'ROOM_ALREADY_STARTED', 'find_joinable_room still raises for a started room'
);
reset role;
select is(
  (select misses from private.code_attempts where user_id = 'a7100000-0000-4000-8000-000000000003'),
  1,
  'only ROOM_NOT_FOUND counts'
);

-- The window expires: the row is reused, no cron.
update private.code_attempts
set window_started_at = now() - interval '10 minutes 1 second'
where user_id = 'a7100000-0000-4000-8000-000000000002';
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a7100000-0000-4000-8000-000000000002","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'a7100000-0000-4000-8000-000000000002', true);
select is(public.join_room('000011', 'Guess Two') ->> 'message', 'ROOM_NOT_FOUND', 'after ten minutes the user may try again');
reset role;
select ok(
  (select misses = 1 and window_started_at = now()
   from private.code_attempts where user_id = 'a7100000-0000-4000-8000-000000000002'),
  'the miss starts a new window in the same row'
);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a7100000-0000-4000-8000-0000000000ff","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'a7100000-0000-4000-8000-0000000000ff', true);
select throws_ok(
  $$select public.join_room('976001', 'Ghost')$$,
  '28000', 'AUTH_REQUIRED', 'a token without an account cannot join'
);
select set_config('request.jwt.claims', '', true);
select set_config('request.jwt.claim.sub', '', true);
select throws_ok(
  $$select public.find_joinable_room('976001')$$,
  '28000', 'AUTH_REQUIRED', 'no session still raises AUTH_REQUIRED'
);
reset role;

-- ---------------------------------------------------------------------------
-- C. Invites are never counted or limited
-- ---------------------------------------------------------------------------
insert into private.code_attempts (user_id, window_started_at, misses)
values
  ('a7100000-0000-4000-8000-000000000004', now(), 10),
  ('a7100000-0000-4000-8000-000000000005', now(), 10);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a7100000-0000-4000-8000-000000000004","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'a7100000-0000-4000-8000-000000000004', true);
select throws_ok(
  $$select public.join_room('976001', 'Friend Four')$$,
  'PT429', 'TOO_MANY_ATTEMPTS', 'the invited friend is limited'
);
select is(
  public.respond_friend_room_invite('a7500000-0000-4000-8000-000000000001', true) ->> 'room_id',
  'a7200000-0000-4000-8000-000000000001',
  'accepting a friend invite works while limited'
);
select set_config('request.jwt.claims', '{"sub":"a7100000-0000-4000-8000-000000000005","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'a7100000-0000-4000-8000-000000000005', true);
select is(
  public.respond_rematch_invite('a7200000-0000-4000-8000-000000000001', true) -> 'player' ->> 'username',
  'Rematch Five',
  'accepting a rematch invite works while limited'
);
select throws_ok(
  $$select public.respond_rematch_invite('a7200000-0000-4000-8000-000000000011', true)$$,
  'P0002', 'ROOM_NOT_FOUND', 'an invite path raises instead of answering with the miss body'
);
reset role;
select is(
  (select array_agg(misses order by user_id) from private.code_attempts
   where user_id in ('a7100000-0000-4000-8000-000000000004', 'a7100000-0000-4000-8000-000000000005')),
  array[10, 10],
  'invites leave the counts alone'
);

-- ---------------------------------------------------------------------------
-- D. Chat: resends and invisible text
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a7100000-0000-4000-8000-000000000003","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'a7100000-0000-4000-8000-000000000003', true);

create temp table jl_first as
select public.send_chat_message('a7200000-0000-4000-8000-000000000004', 'a7400000-0000-4000-8000-000000000004', 'same words') as msg;
create temp table jl_second as
select public.send_chat_message('a7200000-0000-4000-8000-000000000004', 'a7400000-0000-4000-8000-000000000004', '  same words  ') as msg;
select is((select msg from jl_second), (select msg from jl_first), 'a resend within 3 s returns the first message, full payload');
select is(
  (select count(*) from public.messages
   where round_id = 'a7400000-0000-4000-8000-000000000004' and content = 'same words'),
  1::bigint,
  'and stores one row'
);

create temp table jl_ask as
select public.send_chat_message('a7200000-0000-4000-8000-000000000004', 'a7400000-0000-4000-8000-000000000004',
  'same words', 'a7300000-0000-4000-8000-000000000406') as msg;
select isnt((select msg ->> 'id' from jl_ask), (select msg ->> 'id' from jl_first), 'the same text to another target is a new message');
select is(
  public.send_chat_message('a7200000-0000-4000-8000-000000000004', 'a7400000-0000-4000-8000-000000000004',
    'same words', 'a7300000-0000-4000-8000-000000000406') ->> 'id',
  (select msg ->> 'id' from jl_ask),
  'a resent question is answered before the ask cooldown'
);

select public.send_chat_message('a7200000-0000-4000-8000-000000000004', 'a7400000-0000-4000-8000-000000000004', w)
from unnest(array['one', 'two', 'three']) w;
select is(
  public.send_chat_message('a7200000-0000-4000-8000-000000000004', 'a7400000-0000-4000-8000-000000000004', 'same words') ->> 'id',
  (select msg ->> 'id' from jl_first),
  'a resend is answered before the rate limit'
);
select throws_ok(
  $$select public.send_chat_message('a7200000-0000-4000-8000-000000000004', 'a7400000-0000-4000-8000-000000000004', 'four')$$,
  'P0001', 'CHAT_RATE_LIMITED', 'a new message still meets the rate limit'
);
reset role;

update public.messages
set created_at = now() - interval '11 seconds'
where player_id = 'a7300000-0000-4000-8000-000000000403';
set local role authenticated;
select public.send_chat_message('a7200000-0000-4000-8000-000000000004', 'a7400000-0000-4000-8000-000000000004', 'same words');
select is(
  (select count(*) from public.messages
   where player_id = 'a7300000-0000-4000-8000-000000000403' and content = 'same words' and asked_player_id is null),
  2::bigint,
  'after 3 s the same text is a new message'
);

select set_config('request.jwt.claims', '{"sub":"a7100000-0000-4000-8000-000000000006","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'a7100000-0000-4000-8000-000000000006', true);
select throws_ok(
  $$select public.send_chat_message('a7200000-0000-4000-8000-000000000004', 'a7400000-0000-4000-8000-000000000004', E'​​⁠')$$,
  '22023', 'INVALID_CHAT_CONTENT', 'zero-width characters alone are refused'
);
select throws_ok(
  $$select public.send_chat_message('a7200000-0000-4000-8000-000000000004', 'a7400000-0000-4000-8000-000000000004', E'َّ́')$$,
  '22023', 'INVALID_CHAT_CONTENT', 'combining marks without a letter are refused'
);
select throws_ok(
  $$select public.send_chat_message('a7200000-0000-4000-8000-000000000004', 'a7400000-0000-4000-8000-000000000004', E'‏⁦⁩­️\U000e0041  　')$$,
  '22023', 'INVALID_CHAT_CONTENT', 'direction marks, format characters and wide spaces alone are refused'
);
select throws_ok(
  $$select public.send_chat_message('a7200000-0000-4000-8000-000000000004', 'a7400000-0000-4000-8000-000000000004', E'\n\t\n')$$,
  '22023', 'INVALID_CHAT_CONTENT', 'line breaks alone are refused'
);
create temp table jl_visible as
select public.send_chat_message('a7200000-0000-4000-8000-000000000004', 'a7400000-0000-4000-8000-000000000004',
  E'  مَرْحَبًا\nيا ‏جماعة \U0001F469‍\U0001F4BB  ') as msg;
select is(
  (select msg ->> 'content' from jl_visible),
  E'مَرْحَبًا\nيا ‏جماعة \U0001F469‍\U0001F4BB',
  'diacritics, a line break, an RLM and a ZWJ emoji are kept (only the ends are trimmed)'
);
select is(
  (select m.content from public.messages m where m.id = (select (msg ->> 'id')::uuid from jl_visible)),
  E'مَرْحَبًا\nيا ‏جماعة \U0001F469‍\U0001F4BB',
  'and stored unchanged'
);
select lives_ok(
  $$select public.send_chat_message('a7200000-0000-4000-8000-000000000004', 'a7400000-0000-4000-8000-000000000004', E'❤️')$$,
  'an emoji with a variation selector is visible'
);
reset role;

-- ---------------------------------------------------------------------------
-- E. create_cup twice
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a7100000-0000-4000-8000-000000000008","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'a7100000-0000-4000-8000-000000000008', true);
create temp table jl_cup_a as select public.create_cup('  Dup Cup ') as r;
create temp table jl_cup_b as select public.create_cup('Dup Cup') as r;
select is((select r from jl_cup_b), (select r from jl_cup_a), 'creating the same cup twice returns the same id');
select public.create_cup(n) from unnest(array['Cup B', 'Cup C', 'Cup D', 'Cup E']) n;
select is(public.create_cup('Dup Cup'), (select r from jl_cup_a), 'a repeat is answered before the five-cup limit');
select throws_ok($$select public.create_cup('Other Cup')$$, 'P0001', 'CUP_LIMIT_REACHED', 'a new cup still meets the limit');
select public.leave_cup((select (r ->> 'id')::uuid from jl_cup_a));
select isnt(public.create_cup('Dup Cup'), (select r from jl_cup_a), 'after leaving, the same name is a new cup');
reset role;
select is(
  (select count(*) from public.cups where created_by = 'a7100000-0000-4000-8000-000000000008' and name = 'Dup Cup'),
  2::bigint,
  'one row per real create'
);
update public.cups set created_at = created_at - interval '11 seconds'
where created_by = 'a7100000-0000-4000-8000-000000000008' and name = 'Cup B';
set local role authenticated;
select throws_ok($$select public.create_cup('Cup B')$$, 'P0001', 'CUP_LIMIT_REACHED', 'after 10 s the same name is not a repeat');
reset role;

-- ---------------------------------------------------------------------------
-- F. get_vote_state: voter_ids
-- ---------------------------------------------------------------------------
update public.rounds set phase = 'voting' where id = 'a7400000-0000-4000-8000-000000000004';
insert into public.votes (round_id, voter_player_id, voted_player_id)
values
  ('a7400000-0000-4000-8000-000000000004', 'a7300000-0000-4000-8000-000000000406', 'a7300000-0000-4000-8000-000000000401'),
  ('a7400000-0000-4000-8000-000000000004', 'a7300000-0000-4000-8000-000000000401', 'a7300000-0000-4000-8000-000000000408'),
  ('a7400000-0000-4000-8000-000000000004', 'a7300000-0000-4000-8000-000000000408', 'a7300000-0000-4000-8000-000000000401');
-- An offline voter is not counted, like submitted_count.
update public.players set is_online = false where id = 'a7300000-0000-4000-8000-000000000408';

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a7100000-0000-4000-8000-000000000003","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'a7100000-0000-4000-8000-000000000003', true);
select is(
  public.get_vote_state('a7400000-0000-4000-8000-000000000004') -> 'voter_ids',
  '["a7300000-0000-4000-8000-000000000401", "a7300000-0000-4000-8000-000000000406"]'::jsonb,
  'voter_ids lists the online voters, sorted'
);
select ok(
  (select (s ->> 'submitted_count')::integer = jsonb_array_length(s -> 'voter_ids')
   from (select public.get_vote_state('a7400000-0000-4000-8000-000000000004') as s) x),
  'voter_ids follows submitted_count'
);
select is(
  public.get_vote_state('a7400000-0000-4000-8000-000000000004') -> 'votes',
  '{}'::jsonb,
  'targets stay hidden from a player who has not voted'
);
select set_config('request.jwt.claims', '{"sub":"a7100000-0000-4000-8000-000000000007","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'a7100000-0000-4000-8000-000000000007', true);
select is(
  public.get_vote_state('a7400000-0000-4000-8000-000000000012') -> 'voter_ids',
  '[]'::jsonb,
  'a Shared-Device round gets an empty voter_ids'
);

-- ---------------------------------------------------------------------------
-- G. finish_game during a Shared-Device vote
-- ---------------------------------------------------------------------------
select public.finish_game('a7200000-0000-4000-8000-000000000011');
select public.finish_game('a7200000-0000-4000-8000-000000000012');
select public.finish_game('a7200000-0000-4000-8000-000000000013');
reset role;

select is(
  (select array_agg(score order by id) from public.players where room_id = 'a7200000-0000-4000-8000-000000000011'),
  array[0, 0, 0, 20],
  'votes missing: only the imposter gets 20'
);
select ok(
  (select phase = 'voting' and scores_finalized_at is null
   from public.rounds where id = 'a7400000-0000-4000-8000-000000000011'),
  'and the round stays unfinalized'
);
select is(
  (select status from public.rooms where id = 'a7200000-0000-4000-8000-000000000011'),
  'finished',
  'the room is finished'
);
select is(
  (select array_agg(score order by id) from public.players where room_id = 'a7200000-0000-4000-8000-000000000012'),
  array[10, 10, 10, 0],
  'every vote in: the round is finalized with the usual scores'
);
select ok(
  (select phase = 'results' and scores_finalized_at is not null
   from public.rounds where id = 'a7400000-0000-4000-8000-000000000012'),
  'and marked finalized'
);
select is(
  (select array_agg(score order by id) from public.players where room_id = 'a7200000-0000-4000-8000-000000000013'),
  array[0, 0, 0, 0],
  'a round still in hints gives nobody points'
);

set local role authenticated;
select public.finish_game('a7200000-0000-4000-8000-000000000011');
reset role;
select is(
  (select score from public.players where id = 'a7300000-0000-4000-8000-000000001104'),
  20,
  'finishing again changes nothing'
);

-- Online: unchanged, even with a vote in progress.
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a7100000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'a7100000-0000-4000-8000-000000000001', true);
select public.finish_game('a7200000-0000-4000-8000-000000000004');
reset role;
select ok(
  (select bool_and(p.score = 0) from public.players p where p.room_id = 'a7200000-0000-4000-8000-000000000004')
  and (select phase = 'voting' and scores_finalized_at is null
       from public.rounds where id = 'a7400000-0000-4000-8000-000000000004')
  and (select status = 'finished' from public.rooms where id = 'a7200000-0000-4000-8000-000000000004'),
  'an Online game stopped mid-vote finishes without scoring'
);

-- ---------------------------------------------------------------------------
-- H. Stats count games with a finalized round
-- ---------------------------------------------------------------------------
-- Seven: L1 and L3 have no finalized round, O2 has no rounds at all (and Seven
-- has its top score), L2 has one.
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a7100000-0000-4000-8000-000000000007","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'a7100000-0000-4000-8000-000000000007', true);
select is((public.get_my_stats() ->> 'games_played')::int, 1, 'only games with a finalized round count as played');
select is((public.get_my_stats() ->> 'games_won')::int, 0, 'a game without a finalized round is never won');
select is((public.get_my_stats() ->> 'rounds_played')::int, 1, 'rounds_played is unchanged');
reset role;

select * from finish();
rollback;
