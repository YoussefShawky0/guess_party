begin;

select plan(23);

select has_function(
  'public', 'delete_current_account',
  'authenticated account deletion RPC exists'
);
select ok(
  has_function_privilege(
    'authenticated', 'public.delete_current_account()', 'EXECUTE'
  ),
  'authenticated can execute account deletion RPC'
);
select ok(
  not has_function_privilege(
    'anon', 'public.delete_current_account()', 'EXECUTE'
  ),
  'anonymous callers cannot execute account deletion RPC'
);
select ok(
  not has_function_privilege(
    'public', 'public.delete_current_account()', 'EXECUTE'
  ),
  'PUBLIC cannot execute account deletion RPC'
);

-- Prove a caller with no auth.uid() is rejected before any write.
set local role authenticated;
select set_config('request.jwt.claims', '{}', true);
select throws_ok(
  $$select public.delete_current_account()$$,
  '28000', 'AUTH_REQUIRED',
  'missing auth.uid is rejected'
);
reset role;

insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password, created_at, updated_at
)
values (
  '60000000-0000-4000-8000-000000000001',
  '00000000-0000-0000-0000-000000000000',
  'authenticated', 'authenticated', 'delete-me@example.test', '', now(), now()
);

insert into private.player_rewards (user_id, item_id, earned_at)
values ('60000000-0000-4000-8000-000000000001', 'laurel', now());
insert into private.player_looks (user_id, frame_id)
values ('60000000-0000-4000-8000-000000000001', 'laurel');

insert into public.rooms (
  id, host_id, category, max_rounds, max_players, round_duration,
  current_round, room_code, status, game_mode
)
values
  (
    '70000000-0000-4000-8000-000000000001',
    '80000000-0000-4000-8000-000000000001',
    'animals', 3, 4, 60, 0, '960001', 'waiting', 'online'
  ),
  (
    '70000000-0000-4000-8000-000000000002',
    '80000000-0000-4000-8000-000000000003',
    'animals', 3, 4, 60, 0, '960002', 'waiting', 'online'
  );

insert into public.players (
  id, room_id, user_id, username, score, is_host, is_online, created_at
)
values
  (
    '80000000-0000-4000-8000-000000000001',
    '70000000-0000-4000-8000-000000000001',
    '60000000-0000-4000-8000-000000000001',
    'Delete Me', 0, true, true, '2026-01-01'
  ),
  (
    '80000000-0000-4000-8000-000000000002',
    '70000000-0000-4000-8000-000000000001',
    '60000000-0000-4000-8000-000000000002',
    'Remaining Host', 0, false, true, '2026-01-02'
  ),
  (
    '80000000-0000-4000-8000-000000000003',
    '70000000-0000-4000-8000-000000000002',
    '60000000-0000-4000-8000-000000000001',
    'Delete Me Again', 0, true, true, '2026-01-01'
  );

insert into public.rounds (
  id, room_id, imposter_player_id, character_id, round_number,
  phase, phase_end_time, imposter_revealed
)
values (
  '90000000-0000-4000-8000-000000000001',
  '70000000-0000-4000-8000-000000000001',
  '80000000-0000-4000-8000-000000000001',
  (select id from public.characters limit 1),
  1, 'results', now(), true
);

insert into public.hints (id, round_id, player_id, content)
values (
  '91000000-0000-4000-8000-000000000001',
  '90000000-0000-4000-8000-000000000001',
  '80000000-0000-4000-8000-000000000001',
  'A valid hint'
);

insert into public.messages (id, room_id, player_id, content, round_id)
values (
  '92000000-0000-4000-8000-000000000001',
  '70000000-0000-4000-8000-000000000001',
  '80000000-0000-4000-8000-000000000001',
  'A valid message',
  '90000000-0000-4000-8000-000000000001'
);

insert into public.votes (id, round_id, voter_player_id, voted_player_id)
values (
  '93000000-0000-4000-8000-000000000001',
  '90000000-0000-4000-8000-000000000001',
  '80000000-0000-4000-8000-000000000002',
  '80000000-0000-4000-8000-000000000001'
);

insert into public.player_mutes (room_id, muter_player_id, muted_player_id)
values (
  '70000000-0000-4000-8000-000000000001',
  '80000000-0000-4000-8000-000000000002',
  '80000000-0000-4000-8000-000000000001'
);

insert into public.message_reports (
  id, message_id, reporter_player_id, reason, status
)
values (
  '94000000-0000-4000-8000-000000000001',
  '92000000-0000-4000-8000-000000000001',
  '80000000-0000-4000-8000-000000000002',
  'A valid report', 'open'
), (
  '94000000-0000-4000-8000-000000000002',
  '92000000-0000-4000-8000-000000000001',
  '80000000-0000-4000-8000-000000000001',
  'A second valid report', 'open'
);

-- Rematch invites have no foreign key to the account.
insert into public.room_invites (room_id, previous_room_id, user_id, username)
values
  (
    '70000000-0000-4000-8000-000000000002',
    '70000000-0000-4000-8000-000000000001',
    '60000000-0000-4000-8000-000000000001', 'Delete Me'
  ),
  (
    '70000000-0000-4000-8000-000000000002',
    '70000000-0000-4000-8000-000000000001',
    '60000000-0000-4000-8000-000000000002', 'Remaining Host'
  );

set local role authenticated;
select set_config(
  'request.jwt.claims',
  '{"sub":"60000000-0000-4000-8000-000000000001","role":"authenticated"}',
  true
);
select set_config(
  'request.jwt.claim.sub', '60000000-0000-4000-8000-000000000001', true
);
select set_config('request.jwt.claim.role', 'authenticated', true);

select lives_ok(
  $$select public.delete_current_account()$$,
  'authenticated caller can delete the current UID, including an imposter'
);

reset role;

select is(
  (select count(*) from auth.users
   where id = '60000000-0000-4000-8000-000000000001'),
  0::bigint,
  'current Auth UID is deleted'
);
select is(
  (select count(*) from public.players
   where user_id = '60000000-0000-4000-8000-000000000001'),
  0::bigint,
  'all current UID player memberships are deleted'
);
select is(
  (select host_id from public.rooms
   where id = '70000000-0000-4000-8000-000000000001'),
  '60000000-0000-4000-8000-000000000002'::uuid,
  'remaining online player becomes the room host'
);
select is(
  (select status from public.rooms
   where id = '70000000-0000-4000-8000-000000000002'),
  'finished',
  'room with no remaining online players is finished'
);
select is(
  (select imposter_player_id from public.rounds
   where id = '90000000-0000-4000-8000-000000000001'),
  null::uuid,
  'historical round retains its row with an anonymized imposter reference'
);
select is(
  (select count(*) from public.hints where player_id = '80000000-0000-4000-8000-000000000001'),
  0::bigint,
  'player hints are deleted by cascade'
);
select is(
  (select count(*) from public.messages where player_id = '80000000-0000-4000-8000-000000000001'),
  0::bigint,
  'player messages are deleted by cascade'
);
select is(
  (select count(*) from public.message_reports
   where message_id = '92000000-0000-4000-8000-000000000001'
      or reporter_player_id = '80000000-0000-4000-8000-000000000001'),
  0::bigint,
  'reports linked to deleted player data are deleted by cascade'
);
select is(
  (select count(*) from public.votes
   where voter_player_id = '80000000-0000-4000-8000-000000000001'
      or voted_player_id = '80000000-0000-4000-8000-000000000001'),
  0::bigint,
  'player votes are deleted by cascade'
);
select is(
  (select count(*) from public.round_participants
   where player_id = '80000000-0000-4000-8000-000000000001'),
  0::bigint,
  'round memberships are deleted by cascade'
);
select is(
  (select count(*) from public.player_mutes
   where muter_player_id = '80000000-0000-4000-8000-000000000001'
      or muted_player_id = '80000000-0000-4000-8000-000000000001'),
  0::bigint,
  'player mutes are deleted by cascade'
);

select is(
  (select count(*) from public.room_invites
   where user_id = '60000000-0000-4000-8000-000000000001'),
  0::bigint,
  'rematch invites sent to the deleted account are gone'
);
select is(
  (select count(*) from public.room_invites
   where user_id = '60000000-0000-4000-8000-000000000002'),
  1::bigint,
  'rematch invites sent to other players stay'
);
select ok(
  (select strpos(f.src, 'delete from public.room_invites') > 0
      and strpos(f.src, 'delete from public.room_invites') < strpos(f.src, 'private.lock_user_rooms')
   from (select lower(p.prosrc) as src from pg_catalog.pg_proc p
         where p.oid = 'public.delete_current_account()'::regprocedure) f),
  'invites go before the room locks, as accepting a rematch takes them'
);

-- One session cannot show a deadlock (the stress run does), so pin the order:
-- the code attempts row (as join_room), room locks, then the rounds, then the
-- first players write.
select ok(
  (select strpos(f.src, 'from private.code_attempts') > 0
      and strpos(f.src, 'from private.code_attempts') < strpos(f.src, 'private.lock_user_rooms')
      and strpos(f.src, 'private.lock_user_rooms') < strpos(f.src, 'from public.rounds')
      and strpos(f.src, 'from public.rounds') < strpos(f.src, 'update public.players')
   from (select lower(p.prosrc) as src from pg_catalog.pg_proc p
         where p.oid = 'public.delete_current_account()'::regprocedure) f),
  'account deletion locks its code attempts row, then rooms, then rounds, then players'
);

select is(
  (select count(*) from private.player_rewards
   where user_id = '60000000-0000-4000-8000-000000000001'),
  0::bigint,
  'earned rewards are deleted by cascade'
);
select is(
  (select count(*) from private.player_looks
   where user_id = '60000000-0000-4000-8000-000000000001'),
  0::bigint,
  'equipped looks are deleted by cascade'
);

select * from finish();
rollback;
