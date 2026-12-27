begin;
select plan(84);
set local search_path = public, extensions;

create function pg_temp.m_id(p_n integer) returns uuid language sql immutable as $$
  select ('a6600000-0000-4000-8000-' || lpad(p_n::text, 12, '0'))::uuid;
$$;

create function pg_temp.m_sign_in(p_n integer) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', coalesce(pg_temp.m_id(p_n)::text, ''), true);
  perform set_config('request.jwt.claims', case when p_n is null then '{}' else
    jsonb_build_object('sub', pg_temp.m_id(p_n), 'role', 'authenticated')::text end, true);
end;
$$;

insert into auth.users (id, aud, role, email, is_anonymous)
select pg_temp.m_id(n), 'authenticated', 'authenticated',
       case when n <> 1 then 'moderation-' || n || '@example.test' end, n = 1
from generate_series(1, 7) n;

insert into public.rooms (id, host_id, category, max_rounds, max_players, round_duration,
  current_round, room_code, status, game_mode)
select pg_temp.m_id(r), pg_temp.m_id(host), 'animals', 3, 4, 60,
       1, (926000 + r)::text, 'waiting', mode
from (values (101, 1, 'online'), (102, 3, 'online'), (103, 2, 'online'),
             (104, 1, 'local'), (105, 3, 'online')) fixtures(r, host, mode);

insert into public.players (id, room_id, user_id, username, is_host, is_online)
select pg_temp.m_id(p), pg_temp.m_id(r), pg_temp.m_id(u), name, host, p <> 221
from (values (201, 101, 1, 'One', true), (202, 101, 2, 'Two', false),
             (203, 101, 3, 'Three', false), (204, 101, 4, 'Four', false),
             (221, 102, 1, 'One', false), (223, 102, 3, 'Three', true),
             (231, 103, 1, 'One', false), (232, 103, 2, 'Two', true),
             (234, 103, 4, 'Four', false), (235, 103, 6, 'Six', false),
             (241, 104, 1, 'Local One', true),
             (242, 104, 2, 'Local Two', false), (253, 105, 3, 'Three', true)
) fixtures(p, r, u, name, host);

update public.rooms set status = 'active' where id = pg_temp.m_id(101);
update public.rooms set status = 'finished' where id = pg_temp.m_id(103);
insert into public.rounds (id, room_id, imposter_player_id, character_id, round_number, phase, phase_end_time)
select pg_temp.m_id(rd), pg_temp.m_id(r), pg_temp.m_id(p), c.id, 1, phase, '2099-01-01'
from (values (301, 101, 202, 'hints'), (303, 103, 232, 'results')) fixtures(rd, r, p, phase)
cross join (select id from public.characters order by id limit 1) c;

insert into public.messages (id, room_id, round_id, player_id, content)
select pg_temp.m_id(m), pg_temp.m_id(r), pg_temp.m_id(rd), pg_temp.m_id(p), content
from (values (401, 101, 301, 202, 'Legacy evidence'), (402, 101, 301, 202, 'Second message'),
             (403, 101, 301, 203, 'Other author'), (404, 103, 303, 232, 'Old room'),
             (405, 101, 301, 201, 'From the host'), (406, 101, null, 202, 'Unscoped')
) fixtures(m, r, rd, p, content);

insert into public.message_reports (id, message_id, reporter_player_id, reason, status, created_at, reviewed_at)
values (pg_temp.m_id(501), pg_temp.m_id(401), pg_temp.m_id(201), 'Earlier reason', 'reviewed',
  now() - interval '2 days', now() - interval '1 day');
select lives_ok($$select private.migrate_legacy_message_reports()$$, 'migration backfills a surviving legacy report');
select ok(exists (
  select 1 from private.player_reports r where r.id = pg_temp.m_id(501)
    and r.reporter_id = pg_temp.m_id(1) and r.reported_id = pg_temp.m_id(2)
    and r.room_id = pg_temp.m_id(101) and r.message_id = pg_temp.m_id(401)
    and r.reported_name = 'Two' and r.message_text = 'Legacy evidence'
    and r.legacy_reason = 'Earlier reason' and r.category = 'other' and r.status = 'reviewed'
    and r.created_at = now() - interval '2 days' and r.reviewed_at = now() - interval '1 day'
), 'legacy identity, evidence and review fields survive');
select is((select count(*) from public.message_reports), 0::bigint, 'legacy queue is drained');

select ok(not exists (
  select 1 from unnest(array['anon', 'authenticated', 'service_role']) account
  cross join unnest(array['private.player_reports', 'private.account_suspensions',
    'private.open_player_reports', 'private.rematch_invite_origins']) relation
  where has_table_privilege(account, relation, 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER')
), 'moderation records are owner-only');
select ok(not exists (
  select 1 from unnest(array['anon', 'authenticated', 'service_role']) account
  cross join unnest(array['private.suspend_account(uuid,timestamptz,text)', 'private.lift_suspension(uuid)',
    'private.close_report(uuid,text)', 'private.purge_moderation_data()', 'private.migrate_legacy_message_reports()',
    'private.assert_not_suspended(uuid)', 'private.write_player_report(uuid,uuid,text,uuid,text)']) rpc
  where has_function_privilege(account, rpc, 'EXECUTE')
), 'private moderation functions are owner-only');
select ok((select bool_and(has_function_privilege('authenticated', rpc, 'EXECUTE')
  and not has_function_privilege('anon', rpc, 'EXECUTE')
  and not has_function_privilege('service_role', rpc, 'EXECUTE'))
  from unnest(array['public.report_player(uuid,text,uuid)', 'public.report_chat_message(uuid,text)',
    'public.block_room_player(uuid)', 'public.list_chat_messages(uuid,uuid,timestamptz,uuid,integer)',
    'public.create_rematch(uuid,uuid,text,integer,integer,integer,text,text[],text,text[])',
    'public.respond_rematch_invite(uuid,boolean)']) rpc), 'moderated RPCs require the authenticated role');
select ok((select bool_and(relrowsecurity) from pg_class where oid in (
  'private.player_reports'::regclass, 'private.account_suspensions'::regclass, 'private.rematch_invite_origins'::regclass
)) and not exists (select 1 from pg_publication_tables where schemaname = 'private'
  and tablename in ('player_reports', 'account_suspensions', 'rematch_invite_origins')),
  'moderation tables use RLS and stay outside Realtime');

set local role authenticated;
select pg_temp.m_sign_in(null);
select throws_ok($$select public.report_player(pg_temp.m_id(202), 'name')$$,
  '28000', 'AUTH_REQUIRED', 'report requires authentication');
select pg_temp.m_sign_in(7);
select throws_ok($$select public.report_player(pg_temp.m_id(202), 'name')$$,
  '42501', 'REPORT_TARGET_UNAVAILABLE', 'outsider cannot report a seat');
select throws_ok($$select public.block_room_player(pg_temp.m_id(202))$$,
  '42501', 'REPORT_TARGET_UNAVAILABLE', 'outsider cannot block by seat');
reset role;

-- Keep the target's old seat offline, after the round has captured participants.
update public.players set is_online = false where id = pg_temp.m_id(202);
insert into private.player_reports (reported_id, room_id, reported_name, category, created_at)
select pg_temp.m_id(2), pg_temp.m_id(101), 'Two', 'other', now() - interval '91 days'
from generate_series(1, 201);

set local role authenticated;
select pg_temp.m_sign_in(1);
select throws_ok($$select public.report_player(pg_temp.m_id(202), null)$$,
  '22023', 'INVALID_REPORT_CATEGORY', 'category must be selected');
select throws_ok($$select public.report_player(pg_temp.m_id(201), 'other')$$,
  '42501', 'REPORT_TARGET_UNAVAILABLE', 'self report is unavailable');
select throws_ok($$select public.report_player(pg_temp.m_id(242), 'name')$$,
  '42501', 'REPORT_TARGET_UNAVAILABLE', 'Shared-Device seat cannot be reported');
select throws_ok($$select public.block_room_player(pg_temp.m_id(242))$$,
  '42501', 'REPORT_TARGET_UNAVAILABLE', 'Shared-Device seat cannot be blocked');
select throws_ok($$select public.report_player(pg_temp.m_id(202), 'other', pg_temp.m_id(403))$$,
  '42501', 'REPORT_TARGET_UNAVAILABLE', 'forged message author is unavailable');
select throws_ok($$select public.report_player(pg_temp.m_id(202), 'other', pg_temp.m_id(404))$$,
  '42501', 'REPORT_TARGET_UNAVAILABLE', 'message in another room is unavailable');
select throws_ok($$select public.report_player(pg_temp.m_id(202), 'other', pg_temp.m_id(406))$$,
  '42501', 'REPORT_TARGET_UNAVAILABLE', 'unscoped message is unavailable');
select throws_ok($$select public.report_chat_message(pg_temp.m_id(401), ' ')$$,
  '22023', 'INVALID_REPORT_REASON', 'legacy reason validation is preserved');
select is(public.report_chat_message(pg_temp.m_id(401), 'Try again'), pg_temp.m_id(501),
  'legacy retry returns the original ID');
select lives_ok($$select public.report_player(pg_temp.m_id(202), 'name')$$,
  'authenticated guest can report an offline seat');
reset role;
select is((select count(*) from private.player_reports where created_at < now() - interval '90 days'),
  1::bigint, 'new report purges at most 200 old rows');
select ok(exists (
  select 1 from pg_locks where pid = pg_backend_pid() and locktype = 'advisory'
    and classid = 6007 and objsubid = 2 and granted
    and objid::bigint = (hashtext(pg_temp.m_id(1)::text)::bigint & 4294967295)
), 'report writer holds the reporter transaction lock');

set local role authenticated;
select pg_temp.m_sign_in(1);
create temp table moderation_report_ids as
select public.report_player(pg_temp.m_id(202), 'name') as seat_id,
       public.report_chat_message(pg_temp.m_id(403), 'Other reason') as message_id;
select is(public.report_player(pg_temp.m_id(203), 'spam', pg_temp.m_id(403)),
  (select message_id from moderation_report_ids), 'both RPCs deduplicate the same message');
select lives_ok($$select public.report_player(pg_temp.m_id(204), 'other')$$, 'third new report succeeds');
select lives_ok($$select public.report_player(pg_temp.m_id(202), 'abuse', pg_temp.m_id(402))$$,
  'fourth new report stores message evidence');
select lives_ok($$select public.report_player(pg_temp.m_id(234), 'name')$$,
  'fifth new report can target a finished-room member');
select throws_ok($$select public.report_player(pg_temp.m_id(203), 'other')$$,
  'P0001', 'REPORT_RATE_LIMITED', 'sixth new report is limited across both RPCs');
select is(public.report_player(pg_temp.m_id(202), 'other'), (select seat_id from moderation_report_ids),
  'duplicate seat report still returns its ID at the limit');
select is(public.report_chat_message(pg_temp.m_id(403), 'Retry'), (select message_id from moderation_report_ids),
  'duplicate legacy report still returns its ID at the limit');
reset role;

update private.player_reports set created_at = now() - interval '61 minutes'
where reporter_id = pg_temp.m_id(1) and reported_id = pg_temp.m_id(4) and room_id = pg_temp.m_id(101);
set local role authenticated;
select pg_temp.m_sign_in(1);
select lives_ok($$select public.report_player(pg_temp.m_id(203), 'other')$$, 'report slot opens after the rolling hour');
select pg_temp.m_sign_in(3);
select lives_ok($$select public.report_player(pg_temp.m_id(202), 'other')$$, 'another reporter has a separate quota');
reset role;
select is((select distinct open_reporter_count from private.open_player_reports where reported_id = pg_temp.m_id(2)),
  2::bigint, 'open counts use distinct reporter IDs');

-- Create a rematch and transfer the new room's host before accepting its invite.
set local role authenticated;
select pg_temp.m_sign_in(2);
select lives_ok($$select public.create_rematch(pg_temp.m_id(103), pg_temp.m_id(106),
  'animals', 3, 4, 60, 'Two')$$, 'host can issue a rematch invite');
select pg_temp.m_sign_in(4);
select lives_ok($$select public.respond_rematch_invite(pg_temp.m_id(106), true)$$, 'unblocked invite can be accepted');
reset role;
update public.players set is_host = false where room_id = pg_temp.m_id(106) and is_host;
update public.players set is_host = true where room_id = pg_temp.m_id(106) and user_id = pg_temp.m_id(4);
update public.rooms set host_id = pg_temp.m_id(4) where id = pg_temp.m_id(106);

set local role authenticated;
select pg_temp.m_sign_in(1);
select lives_ok($$select public.block_room_player(pg_temp.m_id(202))$$, 'shared Online seat can be blocked');
select is((select count(*) from public.messages where id in (pg_temp.m_id(401), pg_temp.m_id(402))),
  0::bigint, 'message SELECT policy hides blocked senders');
select is((select count(*) from public.list_chat_messages(pg_temp.m_id(101), pg_temp.m_id(301))
  where player_id = pg_temp.m_id(202)), 0::bigint, 'chat pagination hides blocked senders');
select throws_ok($$select public.report_player(pg_temp.m_id(202), 'other', pg_temp.m_id(402))$$,
  '42501', 'REPORT_TARGET_UNAVAILABLE', 'viewer cannot use hidden message as report evidence');
select throws_ok($$select public.respond_rematch_invite(pg_temp.m_id(106), true)$$,
  'P0002', 'INVITE_NOT_FOUND', 'a pending rematch checks the original sender after host transfer');
select pg_temp.m_sign_in(2);
select is((select count(*) from public.messages where id = pg_temp.m_id(405)), 1::bigint, 'block is viewer-directional');
select is((select count(*) from public.list_chat_messages(pg_temp.m_id(101), pg_temp.m_id(301))
  where id = pg_temp.m_id(405)), 1::bigint, 'chat pagination is viewer-directional');
reset role;

insert into public.friendships (user_low, user_high, requested_by, status, responded_at)
values (pg_temp.m_id(1), pg_temp.m_id(3), pg_temp.m_id(3), 'accepted', now()),
       (pg_temp.m_id(1), pg_temp.m_id(4), pg_temp.m_id(4), 'pending', null),
       (pg_temp.m_id(1), pg_temp.m_id(5), pg_temp.m_id(5), 'accepted', now());
insert into public.friend_room_invites (id, room_id, inviter_id, invitee_id)
values (pg_temp.m_id(510), pg_temp.m_id(105), pg_temp.m_id(3), pg_temp.m_id(1));

select throws_ok($$select private.suspend_account(pg_temp.m_id(1), now(), 'Test')$$,
  '22023', 'INVALID_SUSPENSION_EXPIRY', 'owner must choose a future expiry');
select lives_ok($$select private.suspend_account(pg_temp.m_id(1), now() + interval '7 days', 'Test')$$,
  'owner can suspend an account');
select ok((select is_online and is_host from public.players where id = pg_temp.m_id(201)),
  'suspension leaves active presence and host authority alone');

set local role authenticated;
select pg_temp.m_sign_in(1);
select throws_ok($$select public.create_room(pg_temp.m_id(107), 'animals', 3, 4, 60, 'online', 'One')$$,
  'P0001', 'ACCOUNT_SUSPENDED', 'suspended account cannot open an online room');
select throws_ok($$select public.join_room('926105', 'One')$$,
  'P0001', 'ACCOUNT_SUSPENDED', 'suspended account cannot take a new seat');
select throws_ok($$select public.join_room('926102', 'One')$$,
  'P0001', 'ACCOUNT_SUSPENDED', 'suspended account cannot reenter an existing waiting seat');
select throws_ok($$update public.players set is_online = true where id = pg_temp.m_id(221)$$,
  'P0001', 'ACCOUNT_SUSPENDED', 'direct presence update cannot bypass waiting reentry');
select throws_ok($$select public.respond_friend_room_invite(pg_temp.m_id(510), true)$$,
  'P0001', 'ACCOUNT_SUSPENDED', 'accepting a friend invite cannot bypass admission');
select throws_ok($$select public.send_chat_message(pg_temp.m_id(101), pg_temp.m_id(301), 'New chat')$$,
  'P0001', 'ACCOUNT_SUSPENDED', 'suspended account cannot chat in its active game');
select throws_ok($$select public.create_cup('Test Cup')$$,
  'P0001', 'ACCOUNT_SUSPENDED', 'suspended account cannot create a cup');
select throws_ok($$select public.send_friend_request_to_player(pg_temp.m_id(204))$$,
  'P0001', 'ACCOUNT_SUSPENDED', 'suspended account cannot accept a request by sending it back');
select throws_ok($$select public.send_friend_request_to_player(pg_temp.m_id(235))$$,
  'P0001', 'ACCOUNT_SUSPENDED', 'suspended account cannot send a new request');
select lives_ok($$select public.create_room(pg_temp.m_id(108), 'animals', 3, 4, 60,
  'local', 'Local One', array['Local Two', 'Local Three', 'Local Four'])$$,
  'suspended account can create a Shared-Device room');
select lives_ok($$select public.start_game(pg_temp.m_id(108))$$,
  'suspended player can start a Shared-Device game');
select lives_ok($$select public.report_player(pg_temp.m_id(202), 'name')$$, 'a suspended player can report');
select lives_ok($$insert into public.hints (round_id, player_id, content)
  values (pg_temp.m_id(301), pg_temp.m_id(201), 'A required hint')$$,
  'suspended player can submit the required hint');
select lives_ok($$update public.players set is_online = false where id = pg_temp.m_id(201)$$,
  'suspended player can disconnect from an active game');
select lives_ok($$update public.players set is_online = true where id = pg_temp.m_id(201)$$,
  'suspended player can reconnect to an active game');
reset role;
select is((select is_online from public.players where id = pg_temp.m_id(201)), true,
  'active reconnect restores the suspended player presence');

-- Disconnecting the host may transfer control, so exercise host duties with the
-- suspended player back in that role without changing the production rules.
update public.players set is_host = false where room_id = pg_temp.m_id(101) and is_host;
update public.players set is_host = true where id = pg_temp.m_id(201);
update public.rooms set host_id = pg_temp.m_id(1) where id = pg_temp.m_id(101);

set local role authenticated;
select pg_temp.m_sign_in(1);
select lives_ok($$select public.advance_to_voting(pg_temp.m_id(301))$$, 'suspended host can advance to voting');
select lives_ok($$insert into public.votes (round_id, voter_player_id, voted_player_id)
  values (pg_temp.m_id(301), pg_temp.m_id(201), pg_temp.m_id(202))$$, 'suspended player can vote');
select lives_ok($$select public.finalize_voting(pg_temp.m_id(301), 'host_skip')$$,
  'suspended host can finalize voting');
select lives_ok($$select public.finish_game(pg_temp.m_id(101))$$, 'suspended host can finish the running game');
select throws_ok($$select public.create_rematch(pg_temp.m_id(101), pg_temp.m_id(109),
  'animals', 3, 4, 60, 'One')$$, 'P0001', 'ACCOUNT_SUSPENDED', 'suspended host cannot open an online rematch');
reset role;

-- A suspension never changes an already connected waiting seat. Check the
-- outgoing invite trigger using such a seat, without reentering after suspension.
select private.lift_suspension(pg_temp.m_id(1));
update public.players set is_online = true where id = pg_temp.m_id(221);
select private.suspend_account(pg_temp.m_id(1), now() + interval '7 days', 'Test');

set local role authenticated;
select pg_temp.m_sign_in(1);
select throws_ok($$select public.invite_friend_to_room(pg_temp.m_id(102), pg_temp.m_id(5))$$,
  'P0001', 'ACCOUNT_SUSPENDED', 'suspended account cannot send a room invite');
select throws_ok($$select public.send_friend_request_to_player(pg_temp.m_id(203))$$,
  'P0001', 'ACCOUNT_SUSPENDED', 'suspension is checked before handling a friend request');
reset role;

select lives_ok($$select private.lift_suspension(pg_temp.m_id(1))$$, 'owner can lift a suspension');
select is((select count(*) from private.account_suspensions where user_id = pg_temp.m_id(1)),
  0::bigint, 'lifting removes the restriction');
insert into private.account_suspensions values (pg_temp.m_id(1), now() - interval '1 second', 'Expired');
set local role authenticated;
select pg_temp.m_sign_in(1);
select lives_ok($$select public.join_room('926105', 'One')$$, 'expired suspension permits joining without cleanup');
select lives_ok($$select public.send_friend_request_to_player(pg_temp.m_id(235))$$,
  'expired suspension permits a new friend request');
select lives_ok($$select public.invite_friend_to_room(pg_temp.m_id(102), pg_temp.m_id(5))$$,
  'expired suspension permits inviting a friend');
reset role;

select throws_ok($$select private.close_report(pg_temp.m_id(501), 'open')$$,
  '22023', 'INVALID_REPORT_STATUS', 'owner must choose a terminal status');
select lives_ok($$select private.close_report(min(id::text)::uuid, 'dismissed')
  from private.player_reports where reporter_id = pg_temp.m_id(3) and reported_id = pg_temp.m_id(2)$$,
  'owner can dismiss an open report');
select is((select distinct open_reporter_count from private.open_player_reports where reported_id = pg_temp.m_id(2)),
  1::bigint, 'closed reports do not count');

insert into private.player_reports (reported_id, room_id, reported_name, category, created_at)
values (pg_temp.m_id(2), pg_temp.m_id(101), 'Two', 'other', now() - interval '91 days');
select lives_ok($$select private.purge_moderation_data()$$, 'owner can run manual cleanup');
select is((select count(*) from private.player_reports where created_at < now() - interval '90 days'),
  0::bigint, 'manual cleanup removes old reports');
select is((select count(*) from private.account_suspensions where user_id = pg_temp.m_id(1)),
  0::bigint, 'manual cleanup removes expired suspensions');

delete from public.rooms where id = pg_temp.m_id(101);
select ok(exists (select 1 from private.player_reports where id = pg_temp.m_id(501)
  and message_text = 'Legacy evidence'), 'gameplay deletion does not remove the evidence');
select private.suspend_account(pg_temp.m_id(1), now() + interval '7 days', 'Test');
set local role authenticated;
select pg_temp.m_sign_in(1);
select lives_ok($$select public.delete_current_account()$$, 'suspended guest can delete their account');
reset role;
select ok(exists (select 1 from private.player_reports where id = pg_temp.m_id(501)
  and reporter_id is null and reported_id = pg_temp.m_id(2)), 'deleting the reporter detaches their identity');
select is((select distinct open_reporter_count from private.open_player_reports where reported_id = pg_temp.m_id(2)),
  0::bigint, 'deleted reporters are excluded from the open reporter count');
select private.suspend_account(pg_temp.m_id(2), now() + interval '7 days', 'Test');
delete from auth.users where id = pg_temp.m_id(2);
select is((select count(*) from private.player_reports where reported_id = pg_temp.m_id(2)),
  0::bigint, 'deleting the reported account removes its reports');
select is((select count(*) from private.account_suspensions where user_id = pg_temp.m_id(2)),
  0::bigint, 'deleting the reported account removes its suspension');

select * from finish();
rollback;
