begin;

select plan(28);

select has_table('private', 'player_badges', 'earned badges are stored server-side');
select ok(
  (select relrowsecurity from pg_catalog.pg_class where oid = 'private.player_badges'::regclass),
  'player_badges has RLS on'
);
select ok(not exists (
  select 1
  from pg_catalog.pg_class c
  cross join lateral aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
  where c.oid = 'private.player_badges'::regclass
    and a.grantee in (0, 'anon'::regrole, 'authenticated'::regrole, 'service_role'::regrole)
), 'PUBLIC and API roles have no table grants');
select ok(not exists (
  select 1
  from pg_catalog.pg_roles r
  where r.rolname in ('anon', 'authenticated', 'service_role')
    and (has_function_privilege(r.oid, 'private.player_stats(uuid)', 'execute')
      or has_function_privilege(r.oid, 'private.badge_eligibility(jsonb)', 'execute')
      or has_function_privilege(r.oid, 'private.backfill_player_badges()', 'execute'))
), 'private helpers have no client execute privileges');
select ok(
  not has_function_privilege('anon', 'public.get_my_stats()', 'execute')
  and has_function_privilege('authenticated', 'public.get_my_stats()', 'execute'),
  'stats are available to authenticated callers only among app roles'
);
select is(
  (select provolatile::text from pg_catalog.pg_proc where oid = 'public.get_my_stats()'::regprocedure),
  'v', 'get_my_stats is volatile'
);
select is(
  (select provolatile::text from pg_catalog.pg_proc where oid = 'private.player_stats(uuid)'::regprocedure),
  's', 'player_stats is stable'
);
select ok(
  (select bool_and(prosecdef and 'search_path=""' = any(proconfig))
   from pg_catalog.pg_proc
   where oid in ('public.get_my_stats()'::regprocedure, 'private.player_stats(uuid)'::regprocedure)),
  'stats routines are security definer with an empty search_path'
);
select ok(not exists (
  select 1 from pg_catalog.pg_publication_tables
  where schemaname = 'private' and tablename = 'player_badges'
), 'player_badges is outside all publications');

set local role anon;
select throws_ok($$select public.get_my_stats()$$, '42501', 'permission denied for function get_my_stats', 'anon cannot call stats');
reset role;

set local role authenticated;
select set_config('request.jwt.claims', '', true);
select set_config('request.jwt.claim.sub', '', true);
select throws_ok($$select public.get_my_stats()$$, '28000', 'AUTH_REQUIRED', 'stats require a session');
reset role;

select is(
  array(select badge_id from private.badge_eligibility('{"games_played":10}') where eligible
        except select badge_id from private.badge_eligibility('{"games_played":9}') where eligible),
  array['regular'],
  'the tenth game earns regular'
);
select is(
  (select array_agg(badge_id order by badge_order)
   from private.badge_eligibility('{"games_played":49,"games_won":9,"imposter_escapes":4,"correct_votes":19}')
   where eligible),
  array['firstGame', 'regular'],
  'counters one below each higher threshold award only the badges already reached'
);
select is(
  (select array_agg(badge_id order by badge_order)
   from private.badge_eligibility('{"games_played":50,"games_won":10,"imposter_escapes":5,"correct_votes":20}')
   where eligible),
  array['firstGame', 'regular', 'veteran', 'champion', 'masterOfDisguise', 'detective'],
  'thresholds are inclusive'
);

insert into auth.users (id, instance_id, aud, role, email, encrypted_password, created_at, updated_at)
values
  ('ba100000-0000-4000-8000-000000000001', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'badge-a@example.test', '', now(), now()),
  ('ba100000-0000-4000-8000-000000000002', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'badge-b@example.test', '', now(), now());

-- A has no games. B has stored badges in reverse order and no current stats.
insert into private.player_badges (user_id, badge_id)
select 'ba100000-0000-4000-8000-000000000002', badge_id
from unnest(array['detective', 'masterOfDisguise', 'champion', 'veteran', 'regular', 'firstGame'])
  with ordinality as b(badge_id, position)
order by position;

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"ba100000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'ba100000-0000-4000-8000-000000000001', true);
select is(public.get_my_stats() -> 'badges', '[]'::jsonb, 'a new player gets no badges from another account');
reset role;
select is(
  (select count(*) from private.player_badges where user_id = 'ba100000-0000-4000-8000-000000000001'),
  0::bigint, 'reading empty stats grants no badges'
);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"ba100000-0000-4000-8000-000000000002","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'ba100000-0000-4000-8000-000000000002', true);
select is(
  public.get_my_stats() -> 'badges',
  '["firstGame","regular","veteran","champion","masterOfDisguise","detective"]'::jsonb,
  'stored badges follow enum order even when current counters qualify for none'
);
reset role;

insert into public.rooms (id, host_id, category, max_rounds, max_players, round_duration, room_code, status, game_mode)
values ('ba200000-0000-4000-8000-000000000001', 'ba100000-0000-4000-8000-000000000001', 'animals', 2, 4, 60, '962101', 'waiting', 'online');

insert into public.players (id, room_id, user_id, username, score, is_host, is_online)
values ('ba300000-0000-4000-8000-000000000001', 'ba200000-0000-4000-8000-000000000001', 'ba100000-0000-4000-8000-000000000001', 'Badge One', 0, true, true);

update public.rooms set status = 'finished' where id = 'ba200000-0000-4000-8000-000000000001';

insert into public.rounds (id, room_id, imposter_player_id, character_id, round_number, phase, phase_end_time, imposter_revealed, scores_finalized_at)
values ('ba400000-0000-4000-8000-000000000001', 'ba200000-0000-4000-8000-000000000001', 'ba300000-0000-4000-8000-000000000001', (select id from public.characters limit 1), 1, 'results', now(), true, now());

insert into public.round_participants (round_id, player_id)
values ('ba400000-0000-4000-8000-000000000001', 'ba300000-0000-4000-8000-000000000001')
on conflict do nothing;

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"ba100000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'ba100000-0000-4000-8000-000000000001', true);
select is(
  public.get_my_stats(),
  '{"games_played":1,"games_won":0,"rounds_played":1,"rounds_as_imposter":1,"imposter_escapes":1,"correct_votes":0,"badges":["firstGame"]}'::jsonb,
  'reaching the first threshold returns only the caller''s new badge'
);
reset role;
select is(
  (select earned_at from private.player_badges
   where user_id = 'ba100000-0000-4000-8000-000000000001' and badge_id = 'firstGame'),
  now(), 'the award is stored with its earning time'
);

-- Use a distinct timestamp because now() is constant throughout this test.
update private.player_badges set earned_at = '2000-01-01 00:00:00+00'
where user_id = 'ba100000-0000-4000-8000-000000000001';

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"ba100000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'ba100000-0000-4000-8000-000000000001', true);
select is(public.get_my_stats() -> 'badges', '["firstGame"]'::jsonb, 'a second qualifying call returns the same badge');
reset role;
select is(
  (select array_agg(earned_at) from private.player_badges where user_id = 'ba100000-0000-4000-8000-000000000001'),
  array['2000-01-01 00:00:00+00'::timestamptz],
  'the second call adds no row and preserves earned_at'
);

update public.rounds set scores_finalized_at = null where id = 'ba400000-0000-4000-8000-000000000001';

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"ba100000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'ba100000-0000-4000-8000-000000000001', true);
select is(
  public.get_my_stats(),
  '{"games_played":0,"games_won":0,"rounds_played":0,"rounds_as_imposter":0,"imposter_escapes":0,"correct_votes":0,"badges":["firstGame"]}'::jsonb,
  'an earned badge stays when the live counters fall below its threshold'
);
reset role;

delete from auth.users where id = 'ba100000-0000-4000-8000-000000000001';

select is(
  (select count(*) from private.player_badges where user_id = 'ba100000-0000-4000-8000-000000000001'),
  0::bigint, 'deleting the auth account cascades to badges'
);

-- A's old JWT still identifies a player with badge-qualifying history.
update public.rounds set scores_finalized_at = now() where id = 'ba400000-0000-4000-8000-000000000001';

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"ba100000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'ba100000-0000-4000-8000-000000000001', true);
select is(
  public.get_my_stats(),
  '{"games_played":1,"games_won":0,"rounds_played":1,"rounds_as_imposter":1,"imposter_escapes":1,"correct_votes":0,"badges":[]}'::jsonb,
  'a missing auth row returns live stats and no badges without a foreign-key error'
);
reset role;

-- Backfill historical games that the current counters exclude. Forty
-- Shared-Device games and nine Online wins award regular, but not champion.
insert into auth.users (id, instance_id, aud, role, email, encrypted_password, created_at, updated_at)
values ('ba100000-0000-4000-8000-000000000003', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'badge-history@example.test', '', now(), now());

insert into public.rooms (host_id, category, max_rounds, max_players, round_duration, room_code, status, game_mode)
select 'ba100000-0000-4000-8000-000000000003', 'animals', 5, 4, 60, (962200 + n)::text, 'waiting',
       case when n <= 40 then 'local' else 'online' end
from generate_series(1, 50) as g(n);

insert into public.players (room_id, user_id, username, score, is_host, is_online)
select id, host_id, 'Badge History', 10, true, true from public.rooms
where host_id = 'ba100000-0000-4000-8000-000000000003';

insert into public.players (room_id, user_id, username, score, is_host, is_online)
select id, 'ba100000-0000-4000-8000-000000000002', 'Badge Two', 0, false, true
from public.rooms
where host_id = 'ba100000-0000-4000-8000-000000000003'
  and room_code between '962241' and '962245';

update public.rooms set status = 'finished'
where host_id = 'ba100000-0000-4000-8000-000000000003' and room_code <> '962250';

select private.backfill_player_badges();
select is(
  (select array_agg(badge_id order by badge_id) from private.player_badges
   where user_id = 'ba100000-0000-4000-8000-000000000003'),
  array['firstGame', 'regular'],
  'backfill counts finished games in both modes and counts wins only in Online'
);

update public.rooms set status = 'finished'
where host_id = 'ba100000-0000-4000-8000-000000000003' and room_code = '962250';

select private.backfill_player_badges();
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"ba100000-0000-4000-8000-000000000003","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'ba100000-0000-4000-8000-000000000003', true);
select is(
  public.get_my_stats(),
  '{"games_played":0,"games_won":0,"rounds_played":0,"rounds_as_imposter":0,"imposter_escapes":0,"correct_votes":0,"badges":["firstGame","regular","veteran","champion"]}'::jsonb,
  'backfill grants old game and win thresholds without changing live counters'
);
reset role;

select is(
  (select count(*) from private.player_badges where user_id = 'ba100000-0000-4000-8000-000000000001'),
  0::bigint, 'backfill ignores qualifying history for a deleted account'
);

-- In five of those Online rooms, the host escapes once without votes and
-- identifies the other player as imposter in each of four finalized rounds.
insert into public.rounds (room_id, imposter_player_id, character_id, round_number, phase, phase_end_time, imposter_revealed, scores_finalized_at)
select r.id, case when n = 1 then host.id else guest.id end,
       (select id from public.characters limit 1), n, 'results', now(), true, now()
from public.rooms r
join public.players host on host.room_id = r.id and host.user_id = r.host_id
join public.players guest on guest.room_id = r.id and guest.user_id = 'ba100000-0000-4000-8000-000000000002'
cross join generate_series(1, 5) as g(n)
where r.host_id = 'ba100000-0000-4000-8000-000000000003'
  and r.room_code between '962241' and '962245';

insert into public.round_participants (round_id, player_id)
select rd.id, p.id
from public.rounds rd
join public.rooms r on r.id = rd.room_id
join public.players p on p.room_id = r.id
where r.host_id = 'ba100000-0000-4000-8000-000000000003'
on conflict do nothing;

insert into public.votes (round_id, voter_player_id, voted_player_id)
select rd.id, p.id, rd.imposter_player_id
from public.rounds rd
join public.players p on p.room_id = rd.room_id
where p.user_id = 'ba100000-0000-4000-8000-000000000003'
  and rd.round_number > 1;

select private.backfill_player_badges();
select is(
  (select array_agg(badge_id order by badge_id) from private.player_badges
   where user_id = 'ba100000-0000-4000-8000-000000000003'
     and badge_id in ('detective', 'masterOfDisguise')),
  array['detective', 'masterOfDisguise'],
  'backfill awards five escapes and twenty correct votes from finalized Online rounds'
);

select * from finish();
rollback;
