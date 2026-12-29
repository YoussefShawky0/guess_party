begin;
select no_plan();

-- 20270109000000_pre_launch_limits.sql. One session cannot race, so the lock
-- order is pinned by trigger names and statement order; the stress harness
-- covers parallel calls.
--
-- Fixtures (b9 prefixes). Users b91..NN, rooms b92..NN, seats b93..NN.
--   A (online, active)   01 host, 02, 03, 04 (imposter). Round A1 in hints.
--   B (online, waiting)  05 host, 06 (comes back), 22.
--   C (online, active)   07 host, 08, 09, 10, 11 (imposter, deletes account).
--   D (online, finished) 12 host, 02, 03, 04: rematch source.
--   E (online, finished) 13 host, 14: rematch source for the room limit.
--   F (online, waiting)  15 host, 16, 17.
--   G (online, active)   18 host, 15, 19, 20.
-- 13 and 14 create rooms; 26-28 join 14's room; 23-25 for seasons and names.
-- Section M adds users 29-41, rooms 08-11 (H, I, W, R) and seats 81-93.

create function pg_temp.lp_user(p_n text) returns uuid language sql immutable as $$
  select ('b9100000-0000-4000-8000-0000000000' || p_n)::uuid;
$$;
create function pg_temp.lp_room(p_n text) returns uuid language sql immutable as $$
  select ('b9200000-0000-4000-8000-0000000000' || p_n)::uuid;
$$;
create function pg_temp.lp_seat(p_n text) returns uuid language sql immutable as $$
  select ('b9300000-0000-4000-8000-0000000000' || p_n)::uuid;
$$;
create function pg_temp.lp_new(p_n integer) returns uuid language sql immutable as $$
  select ('b9600000-0000-4000-8000-' || lpad(p_n::text, 12, '0'))::uuid;
$$;
create function pg_temp.lp_as(p_n text) returns text language sql as $$
  select set_config('request.jwt.claims',
    jsonb_build_object('sub', pg_temp.lp_user(p_n), 'role', 'authenticated')::text, true);
$$;
-- postgres only (private tables).
create function pg_temp.lp_rev(p_round uuid) returns bigint language sql stable as $$
  select coalesce((select revision from public.round_revisions where round_id = p_round), 0);
$$;
create function pg_temp.lp_changes(p_seat text, p_kind text) returns integer language sql stable as $$
  select coalesce((
    select changes from private.round_change_counts
    where round_id = 'b9400000-0000-4000-8000-000000000001'
      and player_id = pg_temp.lp_seat(p_seat) and kind = p_kind
  ), 0);
$$;
create function pg_temp.lp_uses(p_user text, p_action text) returns integer language sql stable as $$
  select coalesce((
    select uses from private.action_windows
    where user_id = pg_temp.lp_user(p_user) and action = p_action
  ), 0);
$$;

insert into auth.users (id, instance_id, aud, role, email, encrypted_password, created_at, updated_at)
select pg_temp.lp_user(n), '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
       'limits-' || n || '@example.test', '', now(), now()
from unnest(array['01', '02', '03', '04', '05', '06', '07', '08', '09', '10', '11', '12', '13', '14',
                  '15', '16', '17', '18', '19', '20', '22', '23', '24', '25', '26', '27', '28']) u(n);

insert into public.rooms (id, host_id, category, max_rounds, max_players, round_duration, current_round, room_code, status, game_mode)
values
  (pg_temp.lp_room('01'), pg_temp.lp_user('01'), 'animals', 3, 6, 60, 1, '941001', 'waiting', 'online'),
  (pg_temp.lp_room('02'), pg_temp.lp_user('05'), 'animals', 3, 6, 60, 0, '941002', 'waiting', 'online'),
  (pg_temp.lp_room('03'), pg_temp.lp_user('07'), 'animals', 3, 6, 60, 1, '941003', 'waiting', 'online'),
  (pg_temp.lp_room('04'), pg_temp.lp_user('12'), 'animals', 3, 4, 60, 0, '941004', 'waiting', 'online'),
  (pg_temp.lp_room('05'), pg_temp.lp_user('13'), 'animals', 3, 4, 60, 0, '941005', 'waiting', 'online'),
  (pg_temp.lp_room('06'), pg_temp.lp_user('15'), 'animals', 3, 6, 60, 0, '941006', 'waiting', 'online'),
  (pg_temp.lp_room('07'), pg_temp.lp_user('18'), 'animals', 3, 6, 60, 1, '941007', 'waiting', 'online');

insert into public.players (id, room_id, user_id, username, is_host, is_online, created_at, last_seen_at)
values
  (pg_temp.lp_seat('11'), pg_temp.lp_room('01'), pg_temp.lp_user('01'), 'Ann Host', true, true, '2026-01-01', now()),
  (pg_temp.lp_seat('12'), pg_temp.lp_room('01'), pg_temp.lp_user('02'), 'Ann Two', false, true, '2026-01-02', now()),
  (pg_temp.lp_seat('13'), pg_temp.lp_room('01'), pg_temp.lp_user('03'), 'Ann Three', false, true, '2026-01-03', now()),
  (pg_temp.lp_seat('14'), pg_temp.lp_room('01'), pg_temp.lp_user('04'), 'Ann Four', false, true, '2026-01-04', now()),
  (pg_temp.lp_seat('21'), pg_temp.lp_room('02'), pg_temp.lp_user('05'), 'Wait Host', true, true, '2026-01-01', now()),
  (pg_temp.lp_seat('22'), pg_temp.lp_room('02'), pg_temp.lp_user('06'), 'Wait Two', false, true, '2026-01-02', now()),
  (pg_temp.lp_seat('23'), pg_temp.lp_room('02'), pg_temp.lp_user('22'), 'Wait Three', false, true, '2026-01-03', now()),
  (pg_temp.lp_seat('31'), pg_temp.lp_room('03'), pg_temp.lp_user('07'), 'Cora Host', true, true, '2026-01-01', now()),
  (pg_temp.lp_seat('32'), pg_temp.lp_room('03'), pg_temp.lp_user('08'), 'Cora Two', false, true, '2026-01-02', now()),
  (pg_temp.lp_seat('33'), pg_temp.lp_room('03'), pg_temp.lp_user('09'), 'Cora Three', false, true, '2026-01-03', now()),
  (pg_temp.lp_seat('34'), pg_temp.lp_room('03'), pg_temp.lp_user('10'), 'Cora Four', false, true, '2026-01-04', now()),
  (pg_temp.lp_seat('35'), pg_temp.lp_room('03'), pg_temp.lp_user('11'), 'Cora Five', false, true, '2026-01-05', now()),
  (pg_temp.lp_seat('41'), pg_temp.lp_room('04'), pg_temp.lp_user('12'), 'Dina Host', true, true, '2026-01-01', now()),
  (pg_temp.lp_seat('42'), pg_temp.lp_room('04'), pg_temp.lp_user('02'), 'Dina Two', false, true, '2026-01-02', now()),
  (pg_temp.lp_seat('43'), pg_temp.lp_room('04'), pg_temp.lp_user('03'), 'Dina Three', false, true, '2026-01-03', now()),
  (pg_temp.lp_seat('44'), pg_temp.lp_room('04'), pg_temp.lp_user('04'), 'Dina Four', false, true, '2026-01-04', now()),
  (pg_temp.lp_seat('51'), pg_temp.lp_room('05'), pg_temp.lp_user('13'), 'Maker', true, true, '2026-01-01', now()),
  (pg_temp.lp_seat('52'), pg_temp.lp_room('05'), pg_temp.lp_user('14'), 'Other Maker', false, true, '2026-01-02', now()),
  (pg_temp.lp_seat('61'), pg_temp.lp_room('06'), pg_temp.lp_user('15'), 'Fay Host', true, true, '2026-01-01', now()),
  (pg_temp.lp_seat('62'), pg_temp.lp_room('06'), pg_temp.lp_user('16'), 'Fay Two', false, true, '2026-01-02', now() - interval '200 seconds'),
  (pg_temp.lp_seat('63'), pg_temp.lp_room('06'), pg_temp.lp_user('17'), 'Fay Three', false, true, '2026-01-03', now()),
  (pg_temp.lp_seat('71'), pg_temp.lp_room('07'), pg_temp.lp_user('18'), 'Gus Host', true, true, '2026-01-01', now()),
  (pg_temp.lp_seat('72'), pg_temp.lp_room('07'), pg_temp.lp_user('15'), 'Gus Two', false, true, '2026-01-02', now()),
  (pg_temp.lp_seat('73'), pg_temp.lp_room('07'), pg_temp.lp_user('19'), 'Gus Three', false, true, '2026-01-03', now() - interval '61 seconds'),
  (pg_temp.lp_seat('74'), pg_temp.lp_room('07'), pg_temp.lp_user('20'), 'Gus Four', false, true, '2026-01-04', now());

-- current_round is already 1 in A, C and G, so activation creates no round.
update public.rooms set status = 'active'
where id in (pg_temp.lp_room('01'), pg_temp.lp_room('03'), pg_temp.lp_room('07'));
update public.rooms set status = 'finished'
where id in (pg_temp.lp_room('04'), pg_temp.lp_room('05'));

-- Every seat is online, so every seat takes part.
insert into public.rounds (id, room_id, imposter_player_id, character_id, round_number, phase, phase_end_time)
values
  ('b9400000-0000-4000-8000-000000000001', pg_temp.lp_room('01'), pg_temp.lp_seat('14'),
   (select id from public.characters where is_active is true limit 1), 1, 'hints', '2099-01-01'),
  ('b9400000-0000-4000-8000-000000000003', pg_temp.lp_room('03'), pg_temp.lp_seat('35'),
   (select id from public.characters where is_active is true limit 1), 1, 'hints', '2099-01-01');

-- ---------------------------------------------------------------------------
-- A. Catalog and ACLs
-- ---------------------------------------------------------------------------
select has_table('private', 'action_windows', 'account windows live in private.action_windows');
select has_table('private', 'round_change_counts', 'hint and vote counts live in private.round_change_counts');
select ok(
  (select bool_and(c.relrowsecurity) and count(*) = 2 from pg_catalog.pg_class c
   where c.oid in ('private.action_windows'::regclass, 'private.round_change_counts'::regclass)),
  'both new tables have RLS on'
);
select ok(
  not exists (
    select 1
    from unnest(array['private.action_windows', 'private.round_change_counts']) t(name)
    cross join unnest(array['anon', 'authenticated', 'service_role']) r(role_name)
    where has_table_privilege(r.role_name, t.name, 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER')
  ),
  'no client role or service_role can touch the new tables'
);
select ok(
  exists (
    select 1 from pg_catalog.pg_constraint c
    where c.conrelid = 'private.action_windows'::regclass and c.contype = 'f'
      and c.confrelid = 'auth.users'::regclass and c.confdeltype = 'c'
  ),
  'action windows cascade from auth.users'
);
select ok(
  not exists (
    select 1 from pg_catalog.pg_publication_tables ppt
    where ppt.schemaname = 'private' and ppt.tablename in ('action_windows', 'round_change_counts')
  ),
  'the new tables are not in Realtime'
);
select ok(
  not exists (
    select 1
    from unnest(array['private.take_action_slot(uuid,text)', 'private.limit_client_reconnect()',
                      'private.skip_unchanged_round_write()', 'private.count_client_round_change()',
                      'private.friend_person(uuid,jsonb)', 'private.settle_season(uuid,timestamptz,date)']) f(sig)
    cross join unnest(array['anon', 'authenticated', 'service_role']) r(role_name)
    where has_function_privilege(r.role_name, f.sig, 'EXECUTE')
  ),
  'the new and changed private helpers are postgres-only'
);
select ok(
  has_function_privilege('authenticated', 'private.count_round_change(text,uuid,uuid)', 'EXECUTE')
  and not has_function_privilege('anon', 'private.count_round_change(text,uuid,uuid)', 'EXECUTE')
  and not has_function_privilege('service_role', 'private.count_round_change(text,uuid,uuid)', 'EXECUTE'),
  'only the signed-in role reaches the change counter (its invoker trigger runs as the writer)'
);
select ok(
  has_function_privilege('authenticated', 'public.create_room(uuid,text,integer,integer,integer,text,text,text[],text,text[])', 'EXECUTE')
  and not has_function_privilege('anon', 'public.create_room(uuid,text,integer,integer,integer,text,text,text[],text,text[])', 'EXECUTE')
  and has_function_privilege('authenticated', 'public.respond_rematch_invite(uuid,boolean)', 'EXECUTE')
  and not has_function_privilege('anon', 'public.respond_rematch_invite(uuid,boolean)', 'EXECUTE')
  and not has_function_privilege('service_role', 'public.respond_rematch_invite(uuid,boolean)', 'EXECUTE'),
  'changed RPCs keep their grants'
);
select has_trigger('public', 'players', 'trigger_limit_reconnects', 'players limits coming back online');
select has_trigger('public', 'hints', 'trigger_skip_unchanged_hint', 'hints skip unchanged updates');
select has_trigger('public', 'votes', 'trigger_skip_unchanged_vote', 'votes skip unchanged updates');
select has_trigger('public', 'hints', 'count_client_hint_changes', 'hints count client changes');
select has_trigger('public', 'votes', 'count_client_vote_changes', 'votes count client changes');
select ok(
  (select pg_catalog.pg_get_triggerdef(t.oid) ~* 'before update of is_online on public\.players for each row when'
   from pg_catalog.pg_trigger t
   where t.tgrelid = 'public.players'::regclass and t.tgname = 'trigger_limit_reconnects'),
  'the reconnect trigger is a row trigger with a WHEN clause, so heartbeats never call it'
);
select is(
  (select count(*)::integer from pg_catalog.pg_trigger t
   where t.tgenabled = 'O' and (t.tgrelid, t.tgname) in (
     ('public.players'::regclass, 'trigger_absorb_client_heartbeat'),
     ('public.players'::regclass, 'trigger_enforce_room_capacity'),
     ('public.players'::regclass, 'trigger_stamp_client_presence'),
     ('public.hints'::regclass, 'trigger_guard_hint_phase'),
     ('public.votes'::regclass, 'trigger_guard_vote_phase'),
     ('public.hints'::regclass, 'trigger_bump_revision_hints'),
     ('public.votes'::regclass, 'trigger_bump_revision_votes'))),
  7,
  'the triggers named below exist and are enabled'
);
-- Row triggers of one timing fire in name (byte) order.
select ok(
  ('trigger_absorb_client_heartbeat' collate "C") < 'trigger_limit_reconnects'
  and ('trigger_enforce_room_capacity' collate "C") < 'trigger_limit_reconnects'
  and ('trigger_limit_reconnects' collate "C") < 'trigger_stamp_client_presence'
  and ('trigger_guard_hint_phase' collate "C") < 'trigger_skip_unchanged_hint'
  and ('trigger_guard_vote_phase' collate "C") < 'trigger_skip_unchanged_vote'
  and ('count_client_hint_changes' collate "C") < 'trigger_bump_revision_hints'
  and ('count_client_vote_changes' collate "C") < 'trigger_bump_revision_votes',
  'trigger names keep the order: absorb, capacity, limit, stamp; phase guard before skip; count before bump'
);

-- ---------------------------------------------------------------------------
-- B. Hints: no-op upserts, 20 real changes, column guard
-- ---------------------------------------------------------------------------
select set_config('lp.rev0', pg_temp.lp_rev('b9400000-0000-4000-8000-000000000001')::text, true);

set local role authenticated;
select pg_temp.lp_as('02');
-- The statement PostgREST builds for the app's hint upsert.
select lives_ok(
  $$insert into public.hints (round_id, player_id, content)
    values ('b9400000-0000-4000-8000-000000000001', 'b9300000-0000-4000-8000-000000000012', 'first clue')
    on conflict (round_id, player_id) do update
    set round_id = excluded.round_id, player_id = excluded.player_id, content = excluded.content$$,
  'a new hint is written'
);
reset role;
select is(pg_temp.lp_rev('b9400000-0000-4000-8000-000000000001') - current_setting('lp.rev0')::bigint, 1::bigint,
  'a new hint bumps the revision once');
select is(pg_temp.lp_changes('12', 'hint'), 1, 'the first write counts as a change');

set local role authenticated;
select pg_temp.lp_as('02');
select lives_ok(
  $$insert into public.hints (round_id, player_id, content)
    values ('b9400000-0000-4000-8000-000000000001', 'b9300000-0000-4000-8000-000000000012', 'first clue')
    on conflict (round_id, player_id) do update
    set round_id = excluded.round_id, player_id = excluded.player_id, content = excluded.content$$,
  'an identical upsert still succeeds'
);
reset role;
select is(pg_temp.lp_rev('b9400000-0000-4000-8000-000000000001') - current_setting('lp.rev0')::bigint, 1::bigint,
  'an identical upsert bumps nothing');
select is(pg_temp.lp_changes('12', 'hint'), 1, 'an identical upsert is not counted');

set local role authenticated;
select pg_temp.lp_as('02');
select lives_ok(
  $q$do $$
  begin
    for i in 2..20 loop
      insert into public.hints (round_id, player_id, content)
      values ('b9400000-0000-4000-8000-000000000001', 'b9300000-0000-4000-8000-000000000012', 'clue ' || i)
      on conflict (round_id, player_id) do update
      set round_id = excluded.round_id, player_id = excluded.player_id, content = excluded.content;
    end loop;
  end
  $$ $q$,
  'nineteen more edits are accepted'
);
reset role;
select is(pg_temp.lp_changes('12', 'hint'), 20, 'twenty real writes are counted');
select is(pg_temp.lp_rev('b9400000-0000-4000-8000-000000000001') - current_setting('lp.rev0')::bigint, 20::bigint,
  'each real write bumped the revision once');

set local role authenticated;
select pg_temp.lp_as('02');
select throws_ok(
  $$insert into public.hints (round_id, player_id, content)
    values ('b9400000-0000-4000-8000-000000000001', 'b9300000-0000-4000-8000-000000000012', 'clue 21')
    on conflict (round_id, player_id) do update
    set round_id = excluded.round_id, player_id = excluded.player_id, content = excluded.content$$,
  'PT429', 'TOO_MANY_CHANGES',
  'the 21st real hint change is refused'
);
select lives_ok(
  $$insert into public.hints (round_id, player_id, content)
    values ('b9400000-0000-4000-8000-000000000001', 'b9300000-0000-4000-8000-000000000012', 'clue 20')
    on conflict (round_id, player_id) do update
    set round_id = excluded.round_id, player_id = excluded.player_id, content = excluded.content$$,
  'an identical upsert at the limit still succeeds'
);
select throws_ok(
  $$update public.hints set "timestamp" = '2000-01-01T00:00:00Z'
    where round_id = 'b9400000-0000-4000-8000-000000000001' and player_id = 'b9300000-0000-4000-8000-000000000012'$$,
  '42501', 'COLUMN_UPDATE_FORBIDDEN',
  'a client cannot change another hint column'
);
select pg_temp.lp_as('03');
select lives_ok(
  $$insert into public.hints (round_id, player_id, content)
    values ('b9400000-0000-4000-8000-000000000001', 'b9300000-0000-4000-8000-000000000013', 'other clue')
    on conflict (round_id, player_id) do update
    set round_id = excluded.round_id, player_id = excluded.player_id, content = excluded.content$$,
  'another player is counted apart'
);
reset role;
select is(pg_temp.lp_rev('b9400000-0000-4000-8000-000000000001') - current_setting('lp.rev0')::bigint, 21::bigint,
  'refused and identical writes bumped nothing');
select is(
  (select content from public.hints
   where round_id = 'b9400000-0000-4000-8000-000000000001' and player_id = pg_temp.lp_seat('12')),
  'clue 20',
  'the refused change left the hint as it was'
);
select lives_ok(
  $$update public.hints set content = 'server fix'
    where round_id = 'b9400000-0000-4000-8000-000000000001' and player_id = 'b9300000-0000-4000-8000-000000000012'$$,
  'trusted writers are not limited'
);
select is(pg_temp.lp_changes('12', 'hint'), 20, 'trusted writes are not counted');

-- ---------------------------------------------------------------------------
-- C. Votes: same rules, counted apart from hints
-- ---------------------------------------------------------------------------
update public.rounds set phase = 'voting' where id = 'b9400000-0000-4000-8000-000000000001';
select set_config('lp.rev1', pg_temp.lp_rev('b9400000-0000-4000-8000-000000000001')::text, true);

set local role authenticated;
select pg_temp.lp_as('02');
select lives_ok(
  $$insert into public.votes (round_id, voter_player_id, voted_player_id)
    values ('b9400000-0000-4000-8000-000000000001', 'b9300000-0000-4000-8000-000000000012', 'b9300000-0000-4000-8000-000000000013')
    on conflict (round_id, voter_player_id) do update
    set round_id = excluded.round_id, voter_player_id = excluded.voter_player_id, voted_player_id = excluded.voted_player_id$$,
  'a new vote is written'
);
select lives_ok(
  $$insert into public.votes (round_id, voter_player_id, voted_player_id)
    values ('b9400000-0000-4000-8000-000000000001', 'b9300000-0000-4000-8000-000000000012', 'b9300000-0000-4000-8000-000000000013')
    on conflict (round_id, voter_player_id) do update
    set round_id = excluded.round_id, voter_player_id = excluded.voter_player_id, voted_player_id = excluded.voted_player_id$$,
  'the same vote again still succeeds'
);
reset role;
select is(pg_temp.lp_rev('b9400000-0000-4000-8000-000000000001') - current_setting('lp.rev1')::bigint, 1::bigint,
  'the same vote again bumps nothing');
select is(pg_temp.lp_changes('12', 'vote'), 1, 'votes are counted apart from hints');

set local role authenticated;
select pg_temp.lp_as('02');
select lives_ok(
  $q$do $$
  begin
    for i in 2..20 loop
      insert into public.votes (round_id, voter_player_id, voted_player_id)
      values ('b9400000-0000-4000-8000-000000000001', 'b9300000-0000-4000-8000-000000000012',
              case when i % 2 = 0 then 'b9300000-0000-4000-8000-000000000011'::uuid
                   else 'b9300000-0000-4000-8000-000000000013'::uuid end)
      on conflict (round_id, voter_player_id) do update
      set round_id = excluded.round_id, voter_player_id = excluded.voter_player_id, voted_player_id = excluded.voted_player_id;
    end loop;
  end
  $$ $q$,
  'nineteen vote changes are accepted'
);
select throws_ok(
  $$insert into public.votes (round_id, voter_player_id, voted_player_id)
    values ('b9400000-0000-4000-8000-000000000001', 'b9300000-0000-4000-8000-000000000012', 'b9300000-0000-4000-8000-000000000014')
    on conflict (round_id, voter_player_id) do update
    set round_id = excluded.round_id, voter_player_id = excluded.voter_player_id, voted_player_id = excluded.voted_player_id$$,
  'PT429', 'TOO_MANY_CHANGES',
  'the 21st real vote change is refused'
);
select lives_ok(
  $$insert into public.votes (round_id, voter_player_id, voted_player_id)
    values ('b9400000-0000-4000-8000-000000000001', 'b9300000-0000-4000-8000-000000000012', 'b9300000-0000-4000-8000-000000000011')
    on conflict (round_id, voter_player_id) do update
    set round_id = excluded.round_id, voter_player_id = excluded.voter_player_id, voted_player_id = excluded.voted_player_id$$,
  'the same vote at the limit still succeeds'
);
select throws_ok(
  $$update public.votes set created_at = '2000-01-01'
    where round_id = 'b9400000-0000-4000-8000-000000000001' and voter_player_id = 'b9300000-0000-4000-8000-000000000012'$$,
  '42501', 'COLUMN_UPDATE_FORBIDDEN',
  'a client cannot change the vote time'
);
select throws_ok(
  $$update public.votes set voter_player_id = 'b9300000-0000-4000-8000-000000000013'
    where round_id = 'b9400000-0000-4000-8000-000000000001' and voter_player_id = 'b9300000-0000-4000-8000-000000000012'$$,
  '42501', 'COLUMN_UPDATE_FORBIDDEN',
  'a client cannot move a vote to another voter'
);
reset role;
select is(pg_temp.lp_changes('12', 'vote'), 20, 'twenty real vote writes are counted');
select is(pg_temp.lp_rev('b9400000-0000-4000-8000-000000000001') - current_setting('lp.rev1')::bigint, 20::bigint,
  'only real vote writes bumped the revision');
select is(
  (select voted_player_id from public.votes
   where round_id = 'b9400000-0000-4000-8000-000000000001' and voter_player_id = pg_temp.lp_seat('12')),
  pg_temp.lp_seat('11'),
  'the refused vote left the vote as it was'
);

-- A live imposter still never sees the word before results.
set local role authenticated;
select pg_temp.lp_as('04');
select is(
  (select count(*)::integer from public.get_round_for_player_v2('b9400000-0000-4000-8000-000000000001') g
   where g.character_id is null),
  1,
  'a live imposter gets the round, still without the word'
);
select pg_temp.lp_as('02');
select ok(
  (select character_id from public.get_round_for_player_v2('b9400000-0000-4000-8000-000000000001')) is not null,
  'other participants still get the word'
);
reset role;

-- ---------------------------------------------------------------------------
-- D. Coming back online: 60 per account and fixed 10 minutes
-- ---------------------------------------------------------------------------
set local role authenticated;
select pg_temp.lp_as('06');
select lives_ok(
  $q$do $$
  begin
    for i in 1..60 loop
      update public.players set is_online = false, last_seen_at = now()
      where id = 'b9300000-0000-4000-8000-000000000022';
      update public.players set is_online = true, last_seen_at = now()
      where id = 'b9300000-0000-4000-8000-000000000022';
    end loop;
  end
  $$ $q$,
  'sixty returns in one window are accepted'
);
reset role;
select is(pg_temp.lp_uses('06', 'reconnect'), 60, 'each return took one slot');

set local role authenticated;
select pg_temp.lp_as('06');
with heartbeat as (
  update public.players
  set is_online = true, last_seen_at = '2000-01-01T00:00:00Z'
  where id = 'b9300000-0000-4000-8000-000000000022'
  returning 1
)
select is(count(*), 0::bigint, 'a heartbeat at the limit is still absorbed')
from heartbeat;
select lives_ok(
  $$update public.players set is_online = false where id = 'b9300000-0000-4000-8000-000000000022'$$,
  'going offline is always allowed'
);
select throws_ok(
  $$update public.players set is_online = true where id = 'b9300000-0000-4000-8000-000000000022'$$,
  'PT429', 'TOO_MANY_CHANGES',
  'the 61st return in the window is refused'
);
select throws_ok(
  $$select public.join_room('941002', 'Wait Two')$$,
  'PT429', 'TOO_MANY_CHANGES',
  'a rejoin through join_room is a return too'
);
select pg_temp.lp_as('22');
select lives_ok(
  $$update public.players set is_online = false where id = 'b9300000-0000-4000-8000-000000000023'$$,
  'another account goes offline'
);
select lives_ok(
  $$update public.players set is_online = true where id = 'b9300000-0000-4000-8000-000000000023'$$,
  'another account comes back unaffected'
);
reset role;
select is(pg_temp.lp_uses('06', 'reconnect'), 60, 'refused returns and heartbeats took no slot');
select is(pg_temp.lp_uses('22', 'reconnect'), 1, 'the other account has its own window');
select is((select is_online from public.players where id = pg_temp.lp_seat('22')), false, 'the refused return left the seat offline');

update private.action_windows set window_started_at = now() - interval '9 minutes 59 seconds'
where user_id = pg_temp.lp_user('06') and action = 'reconnect';
set local role authenticated;
select pg_temp.lp_as('06');
select throws_ok(
  $$update public.players set is_online = true where id = 'b9300000-0000-4000-8000-000000000022'$$,
  'PT429', 'TOO_MANY_CHANGES',
  'still refused one second before the window ends'
);
reset role;
update private.action_windows set window_started_at = now() - interval '10 minutes'
where user_id = pg_temp.lp_user('06') and action = 'reconnect';
set local role authenticated;
select pg_temp.lp_as('06');
select lives_ok(
  $$update public.players set is_online = true where id = 'b9300000-0000-4000-8000-000000000022'$$,
  'a new window starts after 10 minutes'
);
reset role;
select is(pg_temp.lp_uses('06', 'reconnect'), 1, 'the new window counts from one');
select is((select is_online from public.players where id = pg_temp.lp_seat('22')), true, 'the seat is back online');

-- ---------------------------------------------------------------------------
-- E. New rooms: 30 per account and fixed hour, both modes and rematches
-- ---------------------------------------------------------------------------
set local role authenticated;
select pg_temp.lp_as('13');
select lives_ok(
  $q$do $$
  begin
    for i in 1..29 loop
      perform public.create_room(
        ('b9600000-0000-4000-8000-' || lpad(i::text, 12, '0'))::uuid,
        'animals', 3, 4, 60,
        case when i % 2 = 0 then 'local' else 'online' end,
        'Maker',
        case when i % 2 = 0 then array['Bee', 'Cee', 'Dee'] else array[]::text[] end
      );
    end loop;
  end
  $$ $q$,
  'twenty-nine new rooms in both modes are accepted'
);
reset role;
select is(pg_temp.lp_uses('13', 'create_room'), 29, 'each new room took one slot');

set local role authenticated;
select pg_temp.lp_as('13');
select throws_ok(
  $$select public.create_room('b9600000-0000-4000-8000-000000000050', 'animals', 3, 4, 60, 'online', E'Ali‮ila')$$,
  '22023', 'INVALID_USERNAME',
  'a creation that fails after taking its slot is refused'
);
reset role;
select is(pg_temp.lp_uses('13', 'create_room'), 29, 'a failed creation does not count');

set local role authenticated;
select pg_temp.lp_as('13');
select lives_ok(
  $$select public.create_room('b9600000-0000-4000-8000-000000000030', 'animals', 3, 4, 60, 'online', 'Maker')$$,
  'the 30th new room is accepted'
);
select throws_ok(
  $$select public.create_room('b9600000-0000-4000-8000-000000000031', 'animals', 3, 4, 60, 'online', 'Maker')$$,
  'PT429', 'TOO_MANY_ROOMS',
  'the 31st new room is refused'
);
select throws_ok(
  $$select public.create_room('b9600000-0000-4000-8000-000000000033', 'animals', 3, 4, 60, 'local', 'Maker', array['Bee', 'Cee', 'Dee'])$$,
  'PT429', 'TOO_MANY_ROOMS',
  'Shared-Device rooms share the window'
);
select is(
  (public.create_room('b9600000-0000-4000-8000-000000000030', 'animals', 3, 4, 60, 'online', 'Maker') -> 'room' ->> 'id')::uuid,
  pg_temp.lp_new(30),
  'a replay at the limit returns the same room'
);
select throws_ok(
  $$select public.create_rematch('b9200000-0000-4000-8000-000000000005', 'b9600000-0000-4000-8000-000000000032', 'animals', 3, 4, 60, 'Maker')$$,
  'PT429', 'TOO_MANY_ROOMS',
  'a rematch shares the window'
);
select pg_temp.lp_as('14');
select lives_ok(
  $$select public.create_room('b9600000-0000-4000-8000-000000000040', 'animals', 3, 4, 60, 'online', 'Other Maker')$$,
  'another account is not limited'
);
reset role;
select is(pg_temp.lp_uses('13', 'create_room'), 30, 'the replay and the refusals took no slot');
select is(
  (select count(*) from public.rooms where host_id = pg_temp.lp_user('13') and id <> pg_temp.lp_room('05')),
  30::bigint,
  'exactly thirty rooms were made'
);

update private.action_windows set window_started_at = now() - interval '59 minutes 59 seconds'
where user_id = pg_temp.lp_user('13') and action = 'create_room';
set local role authenticated;
select pg_temp.lp_as('13');
select throws_ok(
  $$select public.create_room('b9600000-0000-4000-8000-000000000031', 'animals', 3, 4, 60, 'online', 'Maker')$$,
  'PT429', 'TOO_MANY_ROOMS',
  'still refused one second before the hour ends'
);
reset role;
update private.action_windows set window_started_at = now() - interval '60 minutes'
where user_id = pg_temp.lp_user('13') and action = 'create_room';
set local role authenticated;
select pg_temp.lp_as('13');
select is(
  (public.create_rematch('b9200000-0000-4000-8000-000000000005', 'b9600000-0000-4000-8000-000000000032', 'animals', 3, 4, 60, 'Maker') -> 'room' ->> 'id')::uuid,
  pg_temp.lp_new(32),
  'a new window starts after 60 minutes'
);
reset role;
select is(pg_temp.lp_uses('13', 'create_room'), 1, 'the new window counts from one');

-- ---------------------------------------------------------------------------
-- F. Normal play still passes
-- ---------------------------------------------------------------------------
select set_config('lp.code40', (select room_code from public.rooms where id = pg_temp.lp_new(40)), true);

set local role authenticated;
select pg_temp.lp_as('26');
select lives_ok($$select public.join_room(current_setting('lp.code40'), 'Joiner A')$$, 'a player joins');
select pg_temp.lp_as('27');
select lives_ok($$select public.join_room(current_setting('lp.code40'), 'Joiner B')$$, 'a second player joins');
select pg_temp.lp_as('28');
select lives_ok($$select public.join_room(current_setting('lp.code40'), 'Joiner C')$$, 'a third player joins');
select pg_temp.lp_as('14');
select lives_ok($$select public.start_game('b9600000-0000-4000-8000-000000000040')$$, 'the host starts the game');
reset role;

select set_config('lp.r40',
  (select id::text from public.rounds where room_id = pg_temp.lp_new(40) and round_number = 1), true);

set local role authenticated;
select pg_temp.lp_as('14');
select lives_ok(
  $$insert into public.hints (round_id, player_id, content)
    select current_setting('lp.r40')::uuid, p.id, 'my clue'
    from public.players p
    where p.room_id = 'b9600000-0000-4000-8000-000000000040' and p.user_id = auth.uid()
    on conflict (round_id, player_id) do update set content = excluded.content$$,
  'the host gives a hint'
);
select pg_temp.lp_as('26');
select lives_ok(
  $$insert into public.hints (round_id, player_id, content)
    select current_setting('lp.r40')::uuid, p.id, 'my clue'
    from public.players p
    where p.room_id = 'b9600000-0000-4000-8000-000000000040' and p.user_id = auth.uid()
    on conflict (round_id, player_id) do update set content = excluded.content$$,
  'a player gives a hint'
);
select pg_temp.lp_as('14');
select lives_ok($$select public.advance_to_voting(current_setting('lp.r40')::uuid)$$, 'the host moves to voting');

select pg_temp.lp_as('26');
select lives_ok(
  $$insert into public.votes (round_id, voter_player_id, voted_player_id)
    select current_setting('lp.r40')::uuid, me.id, host.id
    from public.players me
    join public.players host on host.room_id = me.room_id and host.is_host
    where me.room_id = 'b9600000-0000-4000-8000-000000000040' and me.user_id = auth.uid()
    on conflict (round_id, voter_player_id) do update set voted_player_id = excluded.voted_player_id$$,
  'player A votes'
);
select pg_temp.lp_as('27');
select lives_ok(
  $$insert into public.votes (round_id, voter_player_id, voted_player_id)
    select current_setting('lp.r40')::uuid, me.id, host.id
    from public.players me
    join public.players host on host.room_id = me.room_id and host.is_host
    where me.room_id = 'b9600000-0000-4000-8000-000000000040' and me.user_id = auth.uid()
    on conflict (round_id, voter_player_id) do update set voted_player_id = excluded.voted_player_id$$,
  'player B votes'
);
select pg_temp.lp_as('28');
select lives_ok(
  $$insert into public.votes (round_id, voter_player_id, voted_player_id)
    select current_setting('lp.r40')::uuid, me.id, host.id
    from public.players me
    join public.players host on host.room_id = me.room_id and host.is_host
    where me.room_id = 'b9600000-0000-4000-8000-000000000040' and me.user_id = auth.uid()
    on conflict (round_id, voter_player_id) do update set voted_player_id = excluded.voted_player_id$$,
  'player C votes'
);
select pg_temp.lp_as('14');
select lives_ok(
  $$insert into public.votes (round_id, voter_player_id, voted_player_id)
    select current_setting('lp.r40')::uuid, me.id, target.id
    from public.players me
    join public.players target on target.room_id = me.room_id and target.username = 'Joiner A'
    where me.room_id = 'b9600000-0000-4000-8000-000000000040' and me.user_id = auth.uid()
    on conflict (round_id, voter_player_id) do update set voted_player_id = excluded.voted_player_id$$,
  'the host votes'
);
select is(
  public.finalize_voting(current_setting('lp.r40')::uuid, 'all_votes') ->> 'phase',
  'results',
  'the round is scored once every vote is in'
);
select ok(public.create_next_round('b9600000-0000-4000-8000-000000000040', 2) is not null, 'the next round starts');
select lives_ok($$select public.finish_game('b9600000-0000-4000-8000-000000000040')$$, 'the host finishes the game');
reset role;
select is((select status from public.rooms where id = pg_temp.lp_new(40)), 'finished', 'normal play ends finished');

-- ---------------------------------------------------------------------------
-- G. Stale cleanup: 300 s in waiting rooms, 60 s in active rooms
-- ---------------------------------------------------------------------------
-- F (waiting): 16 silent for 200 s. G (active): 19 silent for 61 s.
set local role authenticated;
select pg_temp.lp_as('15');
select is(
  public.mark_stale_players_offline(60),
  1,
  'the global overload keeps a waiting seat silent for 200 s and drops an active one silent for 61 s'
);
reset role;
select is((select is_online from public.players where id = pg_temp.lp_seat('62')), true, 'the waiting seat is still online');
select is((select is_online from public.players where id = pg_temp.lp_seat('73')), false, 'the active seat went offline');

set local role authenticated;
select pg_temp.lp_as('15');
select is(
  public.mark_stale_players_offline(pg_temp.lp_room('06'), 15),
  0,
  'a waiting room never treats 200 s as stale, whatever the app passes'
);
reset role;
update public.players set last_seen_at = now() - interval '301 seconds' where id = pg_temp.lp_seat('63');
update public.players set last_seen_at = now() - interval '61 seconds' where id = pg_temp.lp_seat('74');
set local role authenticated;
select pg_temp.lp_as('15');
select is(
  public.mark_stale_players_offline(pg_temp.lp_room('06'), 90),
  1,
  'a waiting seat silent for 301 s goes offline'
);
select pg_temp.lp_as('18');
select is(
  public.mark_stale_players_offline(pg_temp.lp_room('07'), 15),
  1,
  'active rooms keep the 60 s floor'
);
reset role;
select is(
  (select array_agg(id order by id) from public.players where room_id = pg_temp.lp_room('06') and is_online),
  array[pg_temp.lp_seat('61'), pg_temp.lp_seat('62')],
  'only the seat past 300 s left the waiting room'
);
select is((select status from public.rooms where id = pg_temp.lp_room('06')), 'waiting', 'the waiting room stays open');

-- ---------------------------------------------------------------------------
-- H. The imposter deletes their account mid-round
-- ---------------------------------------------------------------------------
set local role authenticated;
select pg_temp.lp_as('11');
select lives_ok($$select public.delete_current_account()$$, 'the imposter deletes their account during hints');
reset role;
select ok(
  (select imposter_player_id is null from public.rounds where id = 'b9400000-0000-4000-8000-000000000003'),
  'the round keeps no imposter'
);

set local role authenticated;
select pg_temp.lp_as('08');
select ok(
  (select character_id from public.get_round_for_player_v2('b9400000-0000-4000-8000-000000000003')) is not null,
  'participants see the word again'
);
reset role;
-- Still the caller from the claims; postgres can read the round to compare.
select is(
  (select character_id from public.get_round_for_player_v2('b9400000-0000-4000-8000-000000000003')),
  (select character_id from public.rounds where id = 'b9400000-0000-4000-8000-000000000003'),
  'it is the round''s word'
);

set local role authenticated;
select pg_temp.lp_as('07');
select lives_ok($$select public.advance_to_voting('b9400000-0000-4000-8000-000000000003')$$, 'voting starts without an imposter');
select lives_ok(
  $$insert into public.votes (round_id, voter_player_id, voted_player_id)
    values ('b9400000-0000-4000-8000-000000000003', 'b9300000-0000-4000-8000-000000000031', 'b9300000-0000-4000-8000-000000000032')$$,
  'the host votes'
);
select pg_temp.lp_as('08');
select lives_ok(
  $$insert into public.votes (round_id, voter_player_id, voted_player_id)
    values ('b9400000-0000-4000-8000-000000000003', 'b9300000-0000-4000-8000-000000000032', 'b9300000-0000-4000-8000-000000000031')$$,
  'player two votes'
);
select pg_temp.lp_as('09');
select lives_ok(
  $$insert into public.votes (round_id, voter_player_id, voted_player_id)
    values ('b9400000-0000-4000-8000-000000000003', 'b9300000-0000-4000-8000-000000000033', 'b9300000-0000-4000-8000-000000000031')$$,
  'player three votes'
);
select pg_temp.lp_as('10');
select lives_ok(
  $$insert into public.votes (round_id, voter_player_id, voted_player_id)
    values ('b9400000-0000-4000-8000-000000000003', 'b9300000-0000-4000-8000-000000000034', 'b9300000-0000-4000-8000-000000000031')$$,
  'player four votes'
);
select pg_temp.lp_as('07');
select is(
  (public.finalize_voting('b9400000-0000-4000-8000-000000000003', 'all_votes') ->> 'already_finalized')::boolean,
  false,
  'the round is scored without an imposter'
);
reset role;
select is(
  (select sum(coalesce(score, 0))::integer from public.players where room_id = pg_temp.lp_room('03')),
  0,
  'nobody gets imposter points when no imposter is left'
);
set local role authenticated;
select pg_temp.lp_as('07');
select ok(public.create_next_round(pg_temp.lp_room('03'), 2) is not null, 'the next round starts');
select lives_ok($$select public.finish_game('b9200000-0000-4000-8000-000000000003')$$, 'the game finishes');
reset role;
select ok(
  (select imposter_player_id is not null from public.rounds where room_id = pg_temp.lp_room('03') and round_number = 2),
  'the next round has an imposter again'
);
select is((select status from public.rooms where id = pg_temp.lp_room('03')), 'finished', 'the room is finished');

-- ---------------------------------------------------------------------------
-- I. Accepting a rematch again after a lost reply
-- ---------------------------------------------------------------------------
set local role authenticated;
select pg_temp.lp_as('12');
select lives_ok(
  $$select public.create_rematch('b9200000-0000-4000-8000-000000000004', 'b9200000-0000-4000-8000-000000000090', 'animals', 3, 4, 60, 'Dina Host')$$,
  'the host opens a rematch'
);
select pg_temp.lp_as('02');
select is(
  array(select jsonb_object_keys(public.respond_rematch_invite('b9200000-0000-4000-8000-000000000090', true)) order by 1),
  array['player', 'room'],
  'the first accept answers with a session'
);
select pg_temp.lp_as('03');
select lives_ok(
  $$select public.respond_rematch_invite('b9200000-0000-4000-8000-000000000090', true)$$,
  'a second player accepts'
);
reset role;

-- The game starts (current_round 1: no first round needed) and Three's seat
-- drops offline.
update public.rooms set current_round = 1, status = 'active' where id = pg_temp.lp_room('90');
update public.players set is_online = false where room_id = pg_temp.lp_room('90') and user_id = pg_temp.lp_user('03');

set local role authenticated;
select pg_temp.lp_as('02');
select is(
  array(select jsonb_object_keys(public.respond_rematch_invite('b9200000-0000-4000-8000-000000000090', true)) order by 1),
  array['player', 'room'],
  'accepting again in the started room answers with the same shape'
);
select is(
  (public.respond_rematch_invite('b9200000-0000-4000-8000-000000000090', true) -> 'player' ->> 'id')::uuid,
  (select p.id from public.players p where p.room_id = 'b9200000-0000-4000-8000-000000000090' and p.user_id = auth.uid()),
  'with the caller''s own seat'
);
select is(
  public.respond_rematch_invite('b9200000-0000-4000-8000-000000000090', true) -> 'room' ->> 'status',
  'active',
  'and the started room'
);
select pg_temp.lp_as('03');
select throws_ok(
  $$select public.respond_rematch_invite('b9200000-0000-4000-8000-000000000090', true)$$,
  'P0001', 'ROOM_ALREADY_STARTED',
  'an offline seat does not get back into a started game'
);
select pg_temp.lp_as('04');
select throws_ok(
  $$select public.respond_rematch_invite('b9200000-0000-4000-8000-000000000090', true)$$,
  'P0001', 'ROOM_ALREADY_STARTED',
  'an invitee without a seat still cannot join a started game'
);
reset role;
select private.suspend_account(pg_temp.lp_user('02'), now() + interval '1 day', 'contract check');
set local role authenticated;
select pg_temp.lp_as('02');
select throws_ok(
  $$select public.respond_rematch_invite('b9200000-0000-4000-8000-000000000090', true)$$,
  'P0001', 'ACCOUNT_SUSPENDED',
  'a suspended account gets no replay'
);
reset role;
select is(
  (select array_agg(status order by user_id) from public.room_invites where room_id = pg_temp.lp_room('90')),
  array['accepted', 'accepted', 'pending'],
  'invite statuses are unchanged by the replays'
);

-- ---------------------------------------------------------------------------
-- J. Friend display names
-- ---------------------------------------------------------------------------
select is(
  private.friend_person(pg_temp.lp_user('25'), '{"display_name":"Ali‮X","username":"Mona"}'::jsonb) ->> 'display_name',
  'Mona',
  'an unsafe display name falls back to the username'
);
select is(
  private.friend_person(pg_temp.lp_user('25'), '{"display_name":"​​​","username":"Sa\u0007m"}'::jsonb) ->> 'display_name',
  'Player',
  'two unsafe candidates fall back to Player'
);
select is(
  private.friend_person(pg_temp.lp_user('25'), '{"display_name":"سارة 👩‍💻"}'::jsonb) ->> 'display_name',
  'سارة 👩‍💻',
  'a safe name with an emoji joiner is shown unchanged'
);
select is(
  private.friend_person(pg_temp.lp_user('25'), '{"display_name":"fuck","username":"Mona"}'::jsonb) ->> 'display_name',
  'Player',
  'a blocked name still shows as Player'
);

-- ---------------------------------------------------------------------------
-- K. At most 20 paid games per account and Cairo day
-- ---------------------------------------------------------------------------
insert into private.season_accounts (user_id) values (pg_temp.lp_user('23')), (pg_temp.lp_user('24'));
-- Thursday 7 January 2027: 22 games for 23, one for 24.
insert into private.season_receipts (user_id, room_id, finished_at, played_on, winner)
select pg_temp.lp_user('23'), ('b9800000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid,
       '2027-01-07 10:00:00+02'::timestamptz + n * interval '1 minute', '2027-01-07', false
from generate_series(1, 22) n;
insert into private.season_receipts (user_id, room_id, finished_at, played_on, winner)
values (pg_temp.lp_user('24'), 'b9800000-0000-4000-8000-000000000101', '2027-01-07 10:00:00+02', '2027-01-07', false);

select is(
  (private.settle_season(pg_temp.lp_user('23'), '2027-01-07 23:00:00+02', '2027-01-07') ->> 'coins')::integer,
  29,
  'opening 3, three games at 3, seventeen at 1, then nothing'
);
select is(
  (select array_agg(coins_paid order by finished_at) from private.season_receipts where user_id = pg_temp.lp_user('23')),
  array[3, 3, 3] || array_fill(1, array[17]) || array[0, 0],
  'the 20th game is paid and the 21st and 22nd are settled with 0'
);
select is(
  (select count(*) from private.season_receipts where user_id = pg_temp.lp_user('23') and weekend_credit),
  2::bigint,
  'weekend road credit is unchanged'
);
select is(
  (select coins from private.season_accounts where user_id = pg_temp.lp_user('23')),
  29,
  'the account holds the capped total'
);
select is(
  (private.settle_season(pg_temp.lp_user('24'), '2027-01-07 23:00:00+02', '2027-01-07') ->> 'coins')::integer,
  6,
  'another account is paid as usual'
);
insert into private.season_receipts (user_id, room_id, finished_at, played_on, winner)
values (pg_temp.lp_user('23'), 'b9800000-0000-4000-8000-000000000201', '2027-01-08 12:00:00+02', '2027-01-08', false);
select private.settle_season(pg_temp.lp_user('23'), '2027-01-08 23:00:00+02', '2027-01-08');
select is(
  (select coins_paid from private.season_receipts where room_id = 'b9800000-0000-4000-8000-000000000201'),
  3,
  'the next Cairo day starts a new count'
);

-- ---------------------------------------------------------------------------
-- L. Account deletion with windows
-- ---------------------------------------------------------------------------
set local role authenticated;
select pg_temp.lp_as('06');
select lives_ok($$select public.delete_current_account()$$, 'an account with a window can be deleted');
reset role;
select is(
  (select count(*) from private.action_windows where user_id = pg_temp.lp_user('06')),
  0::bigint,
  'its windows go with it'
);

-- ---------------------------------------------------------------------------
-- M. A new Online host takes part in the open round
-- ---------------------------------------------------------------------------
-- As postgres. Seats are inserted while the rooms wait (the capacity trigger
-- refuses new seats in started rooms); a seat offline when its round is
-- inserted is not a participant and comes back afterwards.
--   H (active, hints)    81 host, 82 (back late, oldest guest), 83, 84.
--   I (active, voting)   85 host, 86 (back late), 87 (drops offline).
--   W (waiting)          88 host, 89 (back late), 90. Old round without 89.
--   R (active, results)  91 host, 92 (back late), 93.
insert into auth.users (id, instance_id, aud, role, email, encrypted_password, created_at, updated_at)
select pg_temp.lp_user(n::text), '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
       'limits-' || n || '@example.test', '', now(), now()
from generate_series(29, 41) n;

insert into public.rooms (id, host_id, category, max_rounds, max_players, round_duration, current_round, room_code, status, game_mode)
values
  (pg_temp.lp_room('08'), pg_temp.lp_user('29'), 'animals', 3, 6, 60, 1, '941008', 'waiting', 'online'),
  (pg_temp.lp_room('09'), pg_temp.lp_user('33'), 'animals', 3, 6, 60, 1, '941009', 'waiting', 'online'),
  (pg_temp.lp_room('10'), pg_temp.lp_user('36'), 'animals', 3, 6, 60, 0, '941010', 'waiting', 'online'),
  (pg_temp.lp_room('11'), pg_temp.lp_user('39'), 'animals', 3, 6, 60, 1, '941011', 'waiting', 'online');

insert into public.players (id, room_id, user_id, username, is_host, is_online, created_at, last_seen_at)
values
  (pg_temp.lp_seat('81'), pg_temp.lp_room('08'), pg_temp.lp_user('29'), 'Hana Host', true, true, '2026-01-01', now()),
  (pg_temp.lp_seat('82'), pg_temp.lp_room('08'), pg_temp.lp_user('30'), 'Hana Late', false, false, '2026-01-02', now()),
  (pg_temp.lp_seat('83'), pg_temp.lp_room('08'), pg_temp.lp_user('31'), 'Hana Three', false, true, '2026-01-03', now()),
  (pg_temp.lp_seat('84'), pg_temp.lp_room('08'), pg_temp.lp_user('32'), 'Hana Four', false, true, '2026-01-04', now()),
  (pg_temp.lp_seat('85'), pg_temp.lp_room('09'), pg_temp.lp_user('33'), 'Iman Host', true, true, '2026-01-01', now()),
  (pg_temp.lp_seat('86'), pg_temp.lp_room('09'), pg_temp.lp_user('34'), 'Iman Late', false, false, '2026-01-02', now()),
  (pg_temp.lp_seat('87'), pg_temp.lp_room('09'), pg_temp.lp_user('35'), 'Iman Three', false, true, '2026-01-03', now()),
  (pg_temp.lp_seat('88'), pg_temp.lp_room('10'), pg_temp.lp_user('36'), 'Wael Host', true, true, '2026-01-01', now()),
  (pg_temp.lp_seat('89'), pg_temp.lp_room('10'), pg_temp.lp_user('37'), 'Wael Late', false, false, '2026-01-02', now()),
  (pg_temp.lp_seat('90'), pg_temp.lp_room('10'), pg_temp.lp_user('38'), 'Wael Three', false, true, '2026-01-03', now()),
  (pg_temp.lp_seat('91'), pg_temp.lp_room('11'), pg_temp.lp_user('39'), 'Rana Host', true, true, '2026-01-01', now()),
  (pg_temp.lp_seat('92'), pg_temp.lp_room('11'), pg_temp.lp_user('40'), 'Rana Late', false, false, '2026-01-02', now()),
  (pg_temp.lp_seat('93'), pg_temp.lp_room('11'), pg_temp.lp_user('41'), 'Rana Three', false, true, '2026-01-03', now());

-- current_round is already 1 in H, I and R, so activation creates no round.
update public.rooms set status = 'active'
where id in (pg_temp.lp_room('08'), pg_temp.lp_room('09'), pg_temp.lp_room('11'));

insert into public.rounds (id, room_id, imposter_player_id, character_id, round_number, phase, phase_end_time)
values
  ('b9400000-0000-4000-8000-000000000008', pg_temp.lp_room('08'), pg_temp.lp_seat('84'),
   (select id from public.characters where is_active is true limit 1), 1, 'hints', '2099-01-01'),
  ('b9400000-0000-4000-8000-000000000009', pg_temp.lp_room('09'), pg_temp.lp_seat('87'),
   (select id from public.characters where is_active is true limit 1), 1, 'voting', '2099-01-01'),
  ('b9400000-0000-4000-8000-000000000010', pg_temp.lp_room('10'), pg_temp.lp_seat('90'),
   (select id from public.characters where is_active is true limit 1), 1, 'hints', '2099-01-01'),
  ('b9400000-0000-4000-8000-000000000011', pg_temp.lp_room('11'), pg_temp.lp_seat('93'),
   (select id from public.characters where is_active is true limit 1), 1, 'hints', '2099-01-01');
update public.rounds set phase = 'results'
where id = 'b9400000-0000-4000-8000-000000000011';

select is(
  (select array_agg(player_id order by player_id) from public.round_participants
   where round_id in ('b9400000-0000-4000-8000-000000000008', 'b9400000-0000-4000-8000-000000000009',
                      'b9400000-0000-4000-8000-000000000010', 'b9400000-0000-4000-8000-000000000011')),
  array[pg_temp.lp_seat('81'), pg_temp.lp_seat('83'), pg_temp.lp_seat('84'), pg_temp.lp_seat('85'),
        pg_temp.lp_seat('87'), pg_temp.lp_seat('88'), pg_temp.lp_seat('90'), pg_temp.lp_seat('91'),
        pg_temp.lp_seat('93')],
  'seats offline when their round started are not participants'
);

update public.players set is_online = true
where id in (pg_temp.lp_seat('82'), pg_temp.lp_seat('86'), pg_temp.lp_seat('89'), pg_temp.lp_seat('92'));
update public.players set is_online = false where id = pg_temp.lp_seat('87');

-- H: the late returner is older than a participant and is not chosen.
update public.players set is_online = false where id = pg_temp.lp_seat('81');
select is(
  (select array_agg(id order by id) from public.players where room_id = pg_temp.lp_room('08') and is_host),
  array[pg_temp.lp_seat('83')],
  'an active room in hints passes over an older late returner for the oldest online participant'
);
select is(
  (select host_id from public.rooms where id = pg_temp.lp_room('08')),
  pg_temp.lp_user('31'),
  'the room host follows the participant seat'
);

-- I: no participant online, so the late returner is chosen as before.
update public.players set is_online = false where id = pg_temp.lp_seat('85');
select is(
  (select array_agg(id order by id) from public.players where room_id = pg_temp.lp_room('09') and is_host),
  array[pg_temp.lp_seat('86')],
  'with no participant online the oldest online seat is chosen'
);
select is(
  (select host_id from public.rooms where id = pg_temp.lp_room('09')),
  pg_temp.lp_user('34'),
  'the room host follows that seat'
);
-- A participant coming back does not replace a current online host.
update public.players set is_online = true where id = pg_temp.lp_seat('87');
select is(
  (select array_agg(id order by id) from public.players where room_id = pg_temp.lp_room('09') and is_host),
  array[pg_temp.lp_seat('86')],
  'a current online host is never replaced by a returning participant'
);

-- W: a waiting room keeps the oldest online seat, even with an old round.
update public.players set is_online = false where id = pg_temp.lp_seat('88');
select is(
  (select array_agg(id order by id) from public.players where room_id = pg_temp.lp_room('10') and is_host),
  array[pg_temp.lp_seat('89')],
  'a waiting room still chooses the oldest online seat'
);
select is(
  (select host_id from public.rooms where id = pg_temp.lp_room('10')),
  pg_temp.lp_user('37'),
  'the waiting room host follows that seat'
);

-- R: a round in results keeps the oldest online seat.
update public.players set is_online = false where id = pg_temp.lp_seat('91');
select is(
  (select array_agg(id order by id) from public.players where room_id = pg_temp.lp_room('11') and is_host),
  array[pg_temp.lp_seat('92')],
  'an active room in results still chooses the oldest online seat'
);
select is(
  (select host_id from public.rooms where id = pg_temp.lp_room('11')),
  pg_temp.lp_user('40'),
  'the results room host follows that seat'
);

select * from finish();
rollback;
