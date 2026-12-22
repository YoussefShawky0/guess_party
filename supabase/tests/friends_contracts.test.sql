begin;

select plan(126);

-- ---------------------------------------------------------------------------
-- Fixtures
-- ---------------------------------------------------------------------------
-- f1..01 Alice   f1..02 Bob     f1..03 Cara (guest, is_anonymous)
-- f1..04 Dan     f1..05 Eve     f1..06 Oldie (old client, no profile)
-- f1..07 Mo (bad metadata)      f1..08 null metadata
-- f1..09 Long (20-character name)
-- f1..0a Zed (200 friends)      f1..0b Yan (50 sent requests)

insert into auth.users (id, instance_id, aud, role, email, encrypted_password, raw_user_meta_data, is_anonymous, created_at, updated_at)
values
  ('f1000000-0000-4000-8000-000000000001', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'fr-alice@example.test', '', '{"display_name":"Alice","avatar_id":"a03"}', false, now(), now()),
  ('f1000000-0000-4000-8000-000000000002', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'fr-bob@example.test', '', '{"display_name":"Bob"}', false, now(), now()),
  ('f1000000-0000-4000-8000-000000000003', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', null, '', '{"username":"Cara"}', true, now(), now()),
  ('f1000000-0000-4000-8000-000000000004', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'fr-dan@example.test', '', '{"display_name":"Dan"}', false, now(), now()),
  ('f1000000-0000-4000-8000-000000000005', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'fr-eve@example.test', '', '{"display_name":"Eve"}', false, now(), now()),
  ('f1000000-0000-4000-8000-000000000006', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'fr-oldie@example.test', '', '{"display_name":"Oldie"}', false, now(), now()),
  ('f1000000-0000-4000-8000-000000000007', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'fr-mo@example.test', '', '{"display_name":42,"username":["Mo"],"avatar_id":7}', false, now(), now()),
  ('f1000000-0000-4000-8000-000000000008', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'hidden-email@example.test', '', null, false, now(), now()),
  ('f1000000-0000-4000-8000-000000000009', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'fr-long@example.test', '', '{"display_name":"Abcdefghijklmnopqrst"}', false, now(), now()),
  ('f1000000-0000-4000-8000-00000000000a', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'fr-zed@example.test', '', '{"display_name":"Zed"}', false, now(), now()),
  ('f1000000-0000-4000-8000-00000000000b', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'fr-yan@example.test', '', '{"display_name":"Yan"}', false, now(), now());

-- 200 accounts befriended by Zed, 50 accounts with a pending request from Yan.
insert into auth.users (id, instance_id, aud, role, email, encrypted_password, created_at, updated_at)
select ('f1900000-0000-4000-8000-' || lpad(g::text, 12, '0'))::uuid,
       '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
       'fr-zfill-' || g || '@example.test', '', now(), now()
from generate_series(1, 200) g;
insert into auth.users (id, instance_id, aud, role, email, encrypted_password, created_at, updated_at)
select ('f1800000-0000-4000-8000-' || lpad(g::text, 12, '0'))::uuid,
       '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
       'fr-yfill-' || g || '@example.test', '', now(), now()
from generate_series(1, 50) g;

insert into public.profiles (user_id, friend_code)
values
  ('f1000000-0000-4000-8000-000000000001', 'AAAA2222'),
  ('f1000000-0000-4000-8000-000000000002', 'BBBB3333'),
  ('f1000000-0000-4000-8000-000000000005', 'EEEE2222'),
  ('f1000000-0000-4000-8000-00000000000a', 'ZZZZ2222'),
  ('f1000000-0000-4000-8000-00000000000b', 'YYYY2222');

insert into public.friendships (user_low, user_high, requested_by, status)
select least('f1000000-0000-4000-8000-00000000000a'::uuid, ('f1900000-0000-4000-8000-' || lpad(g::text, 12, '0'))::uuid),
       greatest('f1000000-0000-4000-8000-00000000000a'::uuid, ('f1900000-0000-4000-8000-' || lpad(g::text, 12, '0'))::uuid),
       'f1000000-0000-4000-8000-00000000000a', 'accepted'
from generate_series(1, 200) g;
insert into public.friendships (user_low, user_high, requested_by, status)
select least('f1000000-0000-4000-8000-00000000000b'::uuid, ('f1800000-0000-4000-8000-' || lpad(g::text, 12, '0'))::uuid),
       greatest('f1000000-0000-4000-8000-00000000000b'::uuid, ('f1800000-0000-4000-8000-' || lpad(g::text, 12, '0'))::uuid),
       'f1000000-0000-4000-8000-00000000000b', 'pending'
from generate_series(1, 50) g;

-- R1 finished Online game (everyone offline on Game Over), R2 Shared-Device,
-- R3 waiting (Alice, max 6), R4 waiting and full (max 4), R5 started,
-- R6 waiting (Bob) with names that collide with Long's.
insert into public.rooms (id, host_id, category, max_rounds, max_players, round_duration, room_code, status, game_mode)
values
  ('f2000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001', 'animals', 3, 6, 60, '971001', 'waiting', 'online'),
  ('f2000000-0000-4000-8000-000000000002', 'f1000000-0000-4000-8000-000000000001', 'animals', 3, 4, 60, '971002', 'waiting', 'local'),
  ('f2000000-0000-4000-8000-000000000003', 'f1000000-0000-4000-8000-000000000001', 'animals', 3, 6, 60, '971003', 'waiting', 'online'),
  ('f2000000-0000-4000-8000-000000000004', 'f1000000-0000-4000-8000-000000000001', 'animals', 3, 4, 60, '971004', 'waiting', 'online'),
  ('f2000000-0000-4000-8000-000000000005', 'f1000000-0000-4000-8000-000000000001', 'animals', 3, 4, 60, '971005', 'waiting', 'online'),
  ('f2000000-0000-4000-8000-000000000006', 'f1000000-0000-4000-8000-000000000002', 'animals', 3, 6, 60, '971006', 'waiting', 'online');

insert into public.players (id, room_id, user_id, username, is_host, is_online, created_at, last_seen_at, avatar_id)
values
  ('f3000000-0000-4000-8000-000000000011', 'f2000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001', 'Alice', true, false, '2026-01-01 00:00:01', now(), null),
  ('f3000000-0000-4000-8000-000000000012', 'f2000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000002', 'Bob', false, false, '2026-01-01 00:00:02', now(), null),
  ('f3000000-0000-4000-8000-000000000013', 'f2000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000003', 'Cara', false, false, '2026-01-01 00:00:03', now(), null),
  ('f3000000-0000-4000-8000-000000000014', 'f2000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000004', 'Dan', false, false, '2026-01-01 00:00:04', now(), null),
  ('f3000000-0000-4000-8000-000000000015', 'f2000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000005', 'Eve', false, false, '2026-01-01 00:00:05', now(), null),
  ('f3000000-0000-4000-8000-000000000016', 'f2000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000006', 'Oldie', false, false, '2026-01-01 00:00:06', now(), null),
  ('f3000000-0000-4000-8000-000000000021', 'f2000000-0000-4000-8000-000000000002', 'f1000000-0000-4000-8000-000000000001', 'Alice', true, true, '2026-01-01 00:00:01', now(), null),
  ('f3000000-0000-4000-8000-000000000022', 'f2000000-0000-4000-8000-000000000002', 'f1700000-0000-4000-8000-000000000022', 'Badr', false, true, '2026-01-01 00:00:02', now(), null),
  ('f3000000-0000-4000-8000-000000000031', 'f2000000-0000-4000-8000-000000000003', 'f1000000-0000-4000-8000-000000000001', 'Alice', true, true, '2026-01-01 00:00:01', now(), null),
  ('f3000000-0000-4000-8000-000000000032', 'f2000000-0000-4000-8000-000000000003', 'f1000000-0000-4000-8000-000000000002', 'Bobby', false, false, '2026-01-01 00:00:02', now(), 'a09'),
  ('f3000000-0000-4000-8000-000000000041', 'f2000000-0000-4000-8000-000000000004', 'f1000000-0000-4000-8000-000000000001', 'Alice', true, true, '2026-01-01 00:00:01', now(), null),
  ('f3000000-0000-4000-8000-000000000042', 'f2000000-0000-4000-8000-000000000004', 'f1700000-0000-4000-8000-000000000042', 'Fill One', false, true, '2026-01-01 00:00:02', now(), null),
  ('f3000000-0000-4000-8000-000000000043', 'f2000000-0000-4000-8000-000000000004', 'f1700000-0000-4000-8000-000000000043', 'Fill Two', false, true, '2026-01-01 00:00:03', now(), null),
  ('f3000000-0000-4000-8000-000000000044', 'f2000000-0000-4000-8000-000000000004', 'f1700000-0000-4000-8000-000000000044', 'Fill Three', false, true, '2026-01-01 00:00:04', now(), null),
  ('f3000000-0000-4000-8000-000000000051', 'f2000000-0000-4000-8000-000000000005', 'f1000000-0000-4000-8000-000000000001', 'Alice', true, true, '2026-01-01 00:00:01', now(), null),
  ('f3000000-0000-4000-8000-000000000052', 'f2000000-0000-4000-8000-000000000005', 'f1700000-0000-4000-8000-000000000052', 'Five One', false, true, '2026-01-01 00:00:02', now(), null),
  ('f3000000-0000-4000-8000-000000000053', 'f2000000-0000-4000-8000-000000000005', 'f1700000-0000-4000-8000-000000000053', 'Five Two', false, true, '2026-01-01 00:00:03', now(), null),
  ('f3000000-0000-4000-8000-000000000054', 'f2000000-0000-4000-8000-000000000005', 'f1700000-0000-4000-8000-000000000054', 'Five Three', false, true, '2026-01-01 00:00:04', now(), null),
  ('f3000000-0000-4000-8000-000000000061', 'f2000000-0000-4000-8000-000000000006', 'f1000000-0000-4000-8000-000000000002', 'Bob', true, true, '2026-01-01 00:00:01', now(), null),
  ('f3000000-0000-4000-8000-000000000062', 'f2000000-0000-4000-8000-000000000006', 'f1700000-0000-4000-8000-000000000062', 'ABCDEFGHIJKLMNOPQRST', false, false, '2026-01-01 00:00:02', now(), null),
  ('f3000000-0000-4000-8000-000000000063', 'f2000000-0000-4000-8000-000000000006', 'f1700000-0000-4000-8000-000000000063', 'abcdefghijklmnopqr 2', false, false, '2026-01-01 00:00:03', now(), null);

-- Players join while waiting (capacity trigger), then the games move on.
update public.rooms set status = 'finished' where id = 'f2000000-0000-4000-8000-000000000001';
update public.rooms set status = 'active' where id = 'f2000000-0000-4000-8000-000000000005';

-- ---------------------------------------------------------------------------
-- Privileges
-- ---------------------------------------------------------------------------

select ok(
  not exists (
    select 1
    from unnest(array[
      'public.get_friends_overview()', 'public.send_friend_request_by_code(text)',
      'public.send_friend_request_to_player(uuid)', 'public.respond_friend_request(uuid,boolean)',
      'public.remove_friend(uuid)', 'public.block_user(uuid)', 'public.unblock_user(uuid)',
      'public.get_room_friend_relations(uuid)', 'public.invite_friend_to_room(uuid,uuid)',
      'public.get_my_room_invites()', 'public.respond_friend_room_invite(uuid,boolean)'
    ]) f(sig)
    where has_function_privilege('anon', f.sig, 'EXECUTE')
       or has_function_privilege('public', f.sig, 'EXECUTE')
  ),
  'anon and PUBLIC cannot execute any friends RPC'
);
select ok(
  not exists (
    select 1
    from unnest(array[
      'public.get_friends_overview()', 'public.send_friend_request_by_code(text)',
      'public.send_friend_request_to_player(uuid)', 'public.respond_friend_request(uuid,boolean)',
      'public.remove_friend(uuid)', 'public.block_user(uuid)', 'public.unblock_user(uuid)',
      'public.get_room_friend_relations(uuid)', 'public.invite_friend_to_room(uuid,uuid)',
      'public.get_my_room_invites()', 'public.respond_friend_room_invite(uuid,boolean)'
    ]) f(sig)
    where not has_function_privilege('authenticated', f.sig, 'EXECUTE')
       or not has_function_privilege('service_role', f.sig, 'EXECUTE')
  ),
  'authenticated and service_role can execute every friends RPC'
);
select ok(
  not exists (
    select 1
    from unnest(array[
      'private.lock_friend_accounts(uuid,uuid)', 'private.friend_person(uuid,jsonb)',
      'private.random_friend_code()', 'private.ensure_friend_code(uuid)',
      'private.request_friend(uuid,uuid)'
    ]) f(sig)
    cross join unnest(array['public', 'anon', 'authenticated', 'service_role']) r(role_name)
    where has_function_privilege(r.role_name, f.sig, 'EXECUTE')
  ),
  'friends helpers are not executable by clients'
);
select ok(
  not exists (
    select 1
    from unnest(array['public.profiles', 'public.friendships', 'public.user_blocks', 'public.friend_room_invites']) t(tbl)
    cross join unnest(array['SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE']) p(priv)
    where has_table_privilege('anon', t.tbl, p.priv)
  ),
  'anon has no privilege on any friends table'
);
select ok(
  not exists (
    select 1
    from unnest(array['public.profiles', 'public.friendships', 'public.user_blocks', 'public.friend_room_invites']) t(tbl)
    cross join unnest(array['SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE']) p(priv)
    where has_table_privilege('authenticated', t.tbl, p.priv)
      and not (t.tbl = 'public.friend_room_invites' and p.priv = 'SELECT')
  )
  and has_table_privilege('authenticated', 'public.friend_room_invites', 'SELECT'),
  'authenticated may only SELECT friend_room_invites'
);
select is(
  (select count(*) from pg_class c join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public'
     and c.relname in ('profiles', 'friendships', 'user_blocks', 'friend_room_invites')
     and c.relrowsecurity),
  4::bigint,
  'RLS is enabled on every friends table'
);
select ok(
  exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'friend_room_invites'
  ),
  'friend_room_invites is in the Realtime publication'
);

-- Signed out (anon role): nothing at all.
set local role anon;
select set_config('request.jwt.claims', '{}', true);
select set_config('request.jwt.claim.sub', '', true);
select throws_ok($$select public.get_friends_overview()$$, '42501', null, 'anon cannot call the friends RPCs');
select throws_ok($$select count(*) from public.friend_room_invites$$, '42501', null, 'anon cannot read invites');
reset role;

-- authenticated role without a user id.
set local role authenticated;
select set_config('request.jwt.claims', '{"role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', '', true);
select throws_ok($$select public.get_friends_overview()$$, '28000', 'AUTH_REQUIRED', 'a session without a user is rejected');

-- Signed-in guest (is_anonymous accounts use the authenticated role).
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000003","role":"authenticated","is_anonymous":true}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000003', true);
select is(
  (select (o -> 'me' ->> 'display_name') || ':' || char_length(o -> 'me' ->> 'friend_code')
   from (select public.get_friends_overview() o) s),
  'Cara:8',
  'a guest gets a friend code on first need and their name from metadata'
);
select is(
  public.get_friends_overview() -> 'me' ->> 'friend_code',
  public.get_friends_overview() -> 'me' ->> 'friend_code',
  'the friend code is permanent'
);
select ok(
  (select public.get_friends_overview() -> 'me' ->> 'friend_code') ~ '^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{8}$',
  'the friend code uses the unambiguous alphabet'
);
select throws_ok($$select * from public.profiles$$, '42501', null, 'clients cannot read profiles');
select throws_ok($$select * from public.friendships$$, '42501', null, 'clients cannot read friendships');
select throws_ok($$select * from public.user_blocks$$, '42501', null, 'clients cannot read blocks');
select throws_ok(
  $$select private.request_friend('f1000000-0000-4000-8000-000000000003', 'f1000000-0000-4000-8000-000000000001')$$,
  '42501', null, 'clients cannot call a private helper'
);
reset role;

-- ---------------------------------------------------------------------------
-- Requests by code
-- ---------------------------------------------------------------------------

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000001', true);
select throws_ok($$select public.send_friend_request_by_code('aaaa-2222')$$, '22023', 'CANNOT_ADD_SELF', 'my own code is refused');
select throws_ok($$select public.send_friend_request_by_code('ZZZZ9999')$$, 'P0002', 'FRIEND_CODE_NOT_FOUND', 'unknown code');
select throws_ok($$select public.send_friend_request_by_code('not a code')$$, 'P0002', 'FRIEND_CODE_NOT_FOUND', 'malformed code');
select throws_ok($$select public.send_friend_request_by_code(null)$$, 'P0002', 'FRIEND_CODE_NOT_FOUND', 'null code');
select is(public.send_friend_request_by_code(' bbbb-3333 '), '{"status":"sent"}'::jsonb, 'code matches without case, spaces or dashes');
select is(public.send_friend_request_by_code('BBBB3333'), '{"status":"sent"}'::jsonb, 'repeating a request answers sent');
select is(
  (select jsonb_array_length(o -> 'outgoing') || ':' || (o -> 'outgoing' -> 0 ->> 'display_name')
   from (select public.get_friends_overview() o) s),
  '1:Bob',
  'the request shows as sent'
);
reset role;

select is(
  (select count(*) || ':' || min(status) || ':' || bool_and(requested_by = 'f1000000-0000-4000-8000-000000000001')
   from public.friendships
   where user_low = 'f1000000-0000-4000-8000-000000000001' and user_high = 'f1000000-0000-4000-8000-000000000002'),
  '1:pending:true',
  'one pending row, requested by Alice'
);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000002","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000002', true);
select is(
  (select (o -> 'incoming' -> 0 ->> 'display_name') || ':' || coalesce(o -> 'incoming' -> 0 ->> 'avatar_id', '-')
          || ':' || (o -> 'incoming' -> 0 ? 'friend_code')::text
   from (select public.get_friends_overview() o) s),
  'Alice:a03:false',
  'the request shows as incoming, without the sender''s code'
);
select is(public.send_friend_request_by_code('aaaa 2222'), '{"status":"accepted"}'::jsonb, 'a mutual request accepts');

select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000001', true);
select is(public.send_friend_request_by_code('BBBB3333'), '{"status":"accepted"}'::jsonb, 'requesting a friend answers accepted');
select is(
  (select (o -> 'friends' -> 0 ->> 'display_name') || ':' || jsonb_array_length(o -> 'outgoing')
   from (select public.get_friends_overview() o) s),
  'Bob:0',
  'Bob is a friend and no longer a sent request'
);
reset role;

-- ---------------------------------------------------------------------------
-- Requests from a room (R1: finished, everyone offline)
-- ---------------------------------------------------------------------------

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000003","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000003', true);
select is(
  public.send_friend_request_to_player('f3000000-0000-4000-8000-000000000014'),
  '{"status":"sent"}'::jsonb,
  'a request from Game Over works after both went offline'
);

select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000004","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000004', true);
select is(
  (select r ->> 'relation' from jsonb_array_elements(public.get_room_friend_relations('f2000000-0000-4000-8000-000000000001')) r
   where r ->> 'player_id' = 'f3000000-0000-4000-8000-000000000013'),
  'incoming',
  'relation incoming'
);
select is(
  (select count(*) || ':' || count(*) filter (where r ->> 'player_id' = 'f3000000-0000-4000-8000-000000000014')
   from jsonb_array_elements(public.get_room_friend_relations('f2000000-0000-4000-8000-000000000001')) r),
  '5:0',
  'relations list everyone else and never me'
);
select lives_ok(
  $$select public.respond_friend_request('f1000000-0000-4000-8000-000000000003', true)$$,
  'accepting a request'
);
select lives_ok(
  $$select public.respond_friend_request('f1000000-0000-4000-8000-000000000003', true)$$,
  'accepting again is a no-op'
);

select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000003","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000003', true);
select is(
  (select r ->> 'relation' from jsonb_array_elements(public.get_room_friend_relations('f2000000-0000-4000-8000-000000000001')) r
   where r ->> 'player_id' = 'f3000000-0000-4000-8000-000000000014'),
  'friends',
  'relation friends'
);
select is(
  public.send_friend_request_to_player('f3000000-0000-4000-8000-000000000011'),
  '{"status":"sent"}'::jsonb,
  'Cara asks Alice'
);
select is(
  (select r ->> 'relation' from jsonb_array_elements(public.get_room_friend_relations('f2000000-0000-4000-8000-000000000001')) r
   where r ->> 'player_id' = 'f3000000-0000-4000-8000-000000000011'),
  'outgoing',
  'relation outgoing'
);

select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000001', true);
select lives_ok(
  $$select public.respond_friend_request('f1000000-0000-4000-8000-000000000003', false)$$,
  'declining a request'
);
select throws_ok(
  $$select public.respond_friend_request('f1000000-0000-4000-8000-000000000003', false)$$,
  'P0002', 'FRIEND_REQUEST_NOT_FOUND', 'nothing left to answer'
);
select lives_ok($$select public.remove_friend('f1000000-0000-4000-8000-000000000002')$$, 'removing a friend');
select lives_ok($$select public.remove_friend('f1000000-0000-4000-8000-000000000002')$$, 'removing again is a no-op');
select is(
  public.send_friend_request_to_player('f3000000-0000-4000-8000-000000000013'),
  '{"status":"sent"}'::jsonb,
  'Alice asks Cara'
);
select lives_ok($$select public.remove_friend('f1000000-0000-4000-8000-000000000003')$$, 'remove_friend cancels my sent request');
select throws_ok(
  $$select public.send_friend_request_to_player('f3000000-0000-4000-8000-000000000022')$$,
  '42501', 'ONLINE_ROOM_REQUIRED', 'no requests from a Shared-Device room'
);
select throws_ok(
  $$select public.get_room_friend_relations('f2000000-0000-4000-8000-000000000002')$$,
  '42501', 'ONLINE_ROOM_REQUIRED', 'no relations for a Shared-Device room'
);
select throws_ok(
  $$select public.send_friend_request_to_player('f3000000-0000-4000-8000-000000000011')$$,
  '22023', 'CANNOT_ADD_SELF', 'my own player row is refused'
);
select is(
  public.send_friend_request_to_player('f3000000-0000-4000-8000-000000000016'),
  '{"status":"sent"}'::jsonb,
  'a target on an old app version without a profile'
);
reset role;

select is(
  (select count(*) from public.friendships
   where user_low = least('f1000000-0000-4000-8000-000000000001'::uuid, 'f1000000-0000-4000-8000-000000000003'::uuid)
     and user_high = greatest('f1000000-0000-4000-8000-000000000001'::uuid, 'f1000000-0000-4000-8000-000000000003'::uuid)),
  0::bigint,
  'declined and cancelled requests leave no row'
);
select is(
  (select count(*) from public.friendships
   where user_low = 'f1000000-0000-4000-8000-000000000001' and user_high = 'f1000000-0000-4000-8000-000000000002'),
  0::bigint,
  'a removed friendship leaves no row'
);
select ok(
  exists (select 1 from public.profiles where user_id = 'f1000000-0000-4000-8000-000000000006' and friend_code ~ '^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{8}$')
  and exists (select 1 from public.friendships where requested_by = 'f1000000-0000-4000-8000-000000000001' and status = 'pending'
              and 'f1000000-0000-4000-8000-000000000006' in (user_low, user_high)),
  'the old-client target got a code and the request'
);

-- Non-members learn nothing about player ids.
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000008","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000008', true);
select throws_ok(
  $$select public.send_friend_request_to_player('f3000000-0000-4000-8000-000000000011')$$,
  '42501', 'ROOM_MEMBER_REQUIRED', 'a non-member cannot add a room player'
);
select throws_ok(
  $$select public.send_friend_request_to_player('f3000000-0000-4000-8000-0000000000ff')$$,
  '42501', 'ROOM_MEMBER_REQUIRED', 'an unknown player id gives the same answer'
);
select throws_ok(
  $$select public.get_room_friend_relations('f2000000-0000-4000-8000-000000000001')$$,
  '42501', 'ROOM_MEMBER_REQUIRED', 'relations are for members only'
);
reset role;

-- ---------------------------------------------------------------------------
-- Limits
-- ---------------------------------------------------------------------------

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-00000000000a","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-00000000000a', true);
select throws_ok($$select public.send_friend_request_by_code('AAAA2222')$$, 'P0001', 'FRIEND_LIMIT_REACHED', '200 friends: no more requests');

select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000001', true);
select is(public.send_friend_request_by_code('ZZZZ2222'), '{"status":"sent"}'::jsonb, 'a request to a full account is stored (only my limits apply)');

select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-00000000000a","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-00000000000a', true);
select throws_ok(
  $$select public.respond_friend_request('f1000000-0000-4000-8000-000000000001', true)$$,
  'P0001', 'FRIEND_LIMIT_REACHED', 'accepting is checked on both people'
);
select lives_ok($$select public.block_user('f1000000-0000-4000-8000-000000000001')$$, 'Zed blocks Alice');

select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-00000000000b","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-00000000000b', true);
select throws_ok($$select public.send_friend_request_by_code('BBBB3333')$$, 'P0001', 'FRIEND_LIMIT_REACHED', '50 sent requests: no more');
select lives_ok($$select public.block_user('f1800000-0000-4000-8000-000000000001')$$, 'Yan blocks one of them');
select is(public.send_friend_request_by_code('BBBB3333'), '{"status":"sent"}'::jsonb, 'a blocked person''s request no longer counts');

-- Alice has no limit problem; Zed (full) blocked her: same answer, nothing stored.
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000001', true);
select is(public.send_friend_request_by_code('ZZZZ2222'), '{"status":"sent"}'::jsonb, 'a blocked request answers sent with no limit error from the other side');
reset role;

select is(
  (select count(*) from public.friendships
   where user_low = least('f1000000-0000-4000-8000-000000000001'::uuid, 'f1000000-0000-4000-8000-00000000000a'::uuid)
     and user_high = greatest('f1000000-0000-4000-8000-000000000001'::uuid, 'f1000000-0000-4000-8000-00000000000a'::uuid)),
  0::bigint,
  'blocking removed the request and nothing new was stored'
);

-- ---------------------------------------------------------------------------
-- Blocks (Eve blocks Dan)
-- ---------------------------------------------------------------------------

insert into public.friendships (user_low, user_high, requested_by, status)
values ('f1000000-0000-4000-8000-000000000004', 'f1000000-0000-4000-8000-000000000005', 'f1000000-0000-4000-8000-000000000004', 'accepted');
insert into public.friend_room_invites (id, room_id, inviter_id, invitee_id)
values
  ('f5000000-0000-4000-8000-000000000003', 'f2000000-0000-4000-8000-000000000003', 'f1000000-0000-4000-8000-000000000005', 'f1000000-0000-4000-8000-000000000004'),
  ('f5000000-0000-4000-8000-000000000004', 'f2000000-0000-4000-8000-000000000006', 'f1000000-0000-4000-8000-000000000004', 'f1000000-0000-4000-8000-000000000005');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000005","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000005', true);
select lives_ok($$select public.block_user('f1000000-0000-4000-8000-000000000004')$$, 'blocking');
select lives_ok($$select public.block_user('f1000000-0000-4000-8000-000000000004')$$, 'blocking again is a no-op');
select throws_ok($$select public.block_user('f1000000-0000-4000-8000-000000000005')$$, '22023', 'CANNOT_ADD_SELF', 'cannot block myself');
select throws_ok($$select public.block_user('f1000000-0000-4000-8000-0000000000ff')$$, 'P0002', 'PLAYER_NOT_FOUND', 'cannot block an unknown account');
reset role;

select is(
  (select count(*) from public.friendships
   where user_low = 'f1000000-0000-4000-8000-000000000004' and user_high = 'f1000000-0000-4000-8000-000000000005'),
  0::bigint,
  'blocking removes the friendship'
);
select is(
  (select array_agg(status order by id) from public.friend_room_invites
   where id in ('f5000000-0000-4000-8000-000000000003', 'f5000000-0000-4000-8000-000000000004')),
  array['cancelled', 'cancelled'],
  'blocking cancels pending room invites both ways'
);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000004","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000004', true);
select is(public.send_friend_request_by_code('eeee-2222'), '{"status":"sent"}'::jsonb, 'a blocked person''s request answers sent');
select is(
  (select r ->> 'relation' from jsonb_array_elements(public.get_room_friend_relations('f2000000-0000-4000-8000-000000000001')) r
   where r ->> 'player_id' = 'f3000000-0000-4000-8000-000000000015'),
  'none',
  'being blocked reads as none'
);

select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000005","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000005', true);
select is(
  (select jsonb_array_length(o -> 'incoming') || ':' || (o -> 'blocked' -> 0 ->> 'display_name')
   from (select public.get_friends_overview() o) s),
  '0:Dan',
  'nothing reaches the blocker; Dan is listed as blocked'
);
select is(
  (select r ->> 'relation' from jsonb_array_elements(public.get_room_friend_relations('f2000000-0000-4000-8000-000000000001')) r
   where r ->> 'player_id' = 'f3000000-0000-4000-8000-000000000014'),
  'blocked',
  'relation blocked for a block I made'
);
select throws_ok(
  $$select public.send_friend_request_to_player('f3000000-0000-4000-8000-000000000014')$$,
  'P0001', 'UNBLOCK_FIRST', 'requesting someone I blocked'
);
select lives_ok($$select public.unblock_user('f1000000-0000-4000-8000-000000000004')$$, 'unblocking');
select lives_ok($$select public.unblock_user('f1000000-0000-4000-8000-000000000004')$$, 'unblocking again is a no-op');
select is(
  public.send_friend_request_to_player('f3000000-0000-4000-8000-000000000014'),
  '{"status":"sent"}'::jsonb,
  'after unblocking a request works again'
);
reset role;

select is(
  (select count(*) from public.friendships
   where user_low = 'f1000000-0000-4000-8000-000000000004' and user_high = 'f1000000-0000-4000-8000-000000000005'
     and requested_by = 'f1000000-0000-4000-8000-000000000005'),
  1::bigint,
  'only the request made after unblocking was stored'
);

-- ---------------------------------------------------------------------------
-- Room invites
-- ---------------------------------------------------------------------------

insert into public.friendships (user_low, user_high, requested_by, status)
values
  ('f1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000002', 'f1000000-0000-4000-8000-000000000001', 'accepted'),
  ('f1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000003', 'f1000000-0000-4000-8000-000000000001', 'accepted'),
  ('f1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000004', 'f1000000-0000-4000-8000-000000000001', 'accepted'),
  ('f1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000007', 'f1000000-0000-4000-8000-000000000001', 'accepted'),
  ('f1000000-0000-4000-8000-000000000002', 'f1000000-0000-4000-8000-000000000009', 'f1000000-0000-4000-8000-000000000002', 'accepted');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000001', true);
select throws_ok(
  $$select public.invite_friend_to_room('f2000000-0000-4000-8000-000000000003', 'f1000000-0000-4000-8000-000000000008')$$,
  '42501', 'NOT_FRIENDS', 'only friends can be invited'
);
select throws_ok(
  $$select public.invite_friend_to_room('f2000000-0000-4000-8000-000000000006', 'f1000000-0000-4000-8000-000000000003')$$,
  '42501', 'ROOM_MEMBER_REQUIRED', 'only an online member can invite'
);
select throws_ok(
  $$select public.invite_friend_to_room('f2000000-0000-4000-8000-000000000005', 'f1000000-0000-4000-8000-000000000003')$$,
  'P0001', 'ROOM_ALREADY_STARTED', 'no invites to a started room'
);
select throws_ok(
  $$select public.invite_friend_to_room('f2000000-0000-4000-8000-000000000002', 'f1000000-0000-4000-8000-000000000003')$$,
  '42501', 'ONLINE_ROOM_REQUIRED', 'no invites to a Shared-Device room'
);
select lives_ok(
  $$select public.invite_friend_to_room('f2000000-0000-4000-8000-000000000003', 'f1000000-0000-4000-8000-000000000003')$$,
  'Alice invites Cara'
);
select lives_ok(
  $$select public.invite_friend_to_room('f2000000-0000-4000-8000-000000000003', 'f1000000-0000-4000-8000-000000000003')$$,
  'inviting again while pending is a no-op'
);
select is((select count(*) from public.friend_room_invites), 0::bigint, 'the inviter sees no invite rows');
reset role;

select set_config('test.inv_c', (
  select id::text from public.friend_room_invites
  where room_id = 'f2000000-0000-4000-8000-000000000003' and invitee_id = 'f1000000-0000-4000-8000-000000000003'
), true);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000003","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000003', true);
select is(
  (select jsonb_array_length(x) || ':' || (x -> 0 ->> 'id') || ':' || (x -> 0 -> 'inviter' ->> 'display_name') || ':'
          || (x -> 0 -> 'inviter' ->> 'avatar_id') || ':' || ((x -> 0 ->> 'expires_in_seconds')::integer between 1 and 1800)
   from (select public.get_my_room_invites() x) s),
  '1:' || current_setting('test.inv_c') || ':Alice:a03:true',
  'the invitee lists the invite with the inviter and a relative expiry'
);
select is((select count(*) from public.friend_room_invites), 1::bigint, 'the invitee sees their own invite row');
select throws_ok(
  $$insert into public.friend_room_invites (room_id, inviter_id, invitee_id) values ('f2000000-0000-4000-8000-000000000003', 'f1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000003')$$,
  '42501', null, 'clients cannot insert invites'
);
select throws_ok(
  $$update public.friend_room_invites set status = 'accepted'$$,
  '42501', null, 'clients cannot update invites'
);
select ok(public.respond_friend_room_invite(current_setting('test.inv_c')::uuid, false) is null, 'declining returns null');

select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000001', true);
select throws_ok(
  format('select public.respond_friend_room_invite(%L, true)', current_setting('test.inv_c')),
  'P0002', 'INVITE_NOT_FOUND', 'only the invitee can answer'
);
select lives_ok(
  $$select public.invite_friend_to_room('f2000000-0000-4000-8000-000000000003', 'f1000000-0000-4000-8000-000000000003')$$,
  'inviting after a decline'
);
select lives_ok(
  $$select public.invite_friend_to_room('f2000000-0000-4000-8000-000000000003', 'f1000000-0000-4000-8000-000000000004')$$,
  'Alice invites Dan'
);
reset role;

select is(
  (select count(*) || ':' || min(status) from public.friend_room_invites
   where room_id = 'f2000000-0000-4000-8000-000000000003' and invitee_id = 'f1000000-0000-4000-8000-000000000003'),
  '1:declined',
  'a declined invite makes a new invite a no-op'
);

-- Dan's invite expires.
select set_config('test.inv_d_old', (
  select id::text from public.friend_room_invites
  where room_id = 'f2000000-0000-4000-8000-000000000003' and invitee_id = 'f1000000-0000-4000-8000-000000000004'
    and status = 'pending'
), true);
update public.friend_room_invites
set created_at = now() - interval '31 minutes'
where id = current_setting('test.inv_d_old')::uuid;

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000004","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000004', true);
select is(public.get_my_room_invites(), '[]'::jsonb, 'an expired invite is not listed');
select throws_ok(
  format('select public.respond_friend_room_invite(%L, true)', current_setting('test.inv_d_old')),
  'P0001', 'INVITE_EXPIRED', 'an expired invite cannot be accepted'
);

select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000001', true);
select lives_ok(
  $$select public.invite_friend_to_room('f2000000-0000-4000-8000-000000000003', 'f1000000-0000-4000-8000-000000000004')$$,
  'inviting Dan again'
);
reset role;

select ok(
  (select i.id <> current_setting('test.inv_d_old')::uuid
          and i.created_at > now() - interval '1 minute'
   from public.friend_room_invites i
   where i.room_id = 'f2000000-0000-4000-8000-000000000003'
     and i.invitee_id = 'f1000000-0000-4000-8000-000000000004'
     and i.status = 'pending')
  and (select status from public.friend_room_invites where id = current_setting('test.inv_d_old')::uuid) = 'cancelled',
  'an expired invite is replaced by one with a new id and created_at'
);
select set_config('test.inv_d', (
  select id::text from public.friend_room_invites
  where room_id = 'f2000000-0000-4000-8000-000000000003' and invitee_id = 'f1000000-0000-4000-8000-000000000004'
    and status = 'pending'
), true);

-- Declining an expired invite works.
insert into public.friend_room_invites (id, room_id, inviter_id, invitee_id, created_at)
values ('f5000000-0000-4000-8000-000000000001', 'f2000000-0000-4000-8000-000000000004', 'f1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000008', now() - interval '1 hour');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000008","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000008', true);
select lives_ok(
  $$select public.respond_friend_room_invite('f5000000-0000-4000-8000-000000000001', false)$$,
  'declining an expired invite raises nothing'
);

-- Dan accepts, twice.
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000004","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000004', true);
select is(
  public.respond_friend_room_invite(current_setting('test.inv_d')::uuid, true),
  jsonb_build_object('room_id', 'f2000000-0000-4000-8000-000000000003', 'username', 'Dan'),
  'accepting joins the room under the profile name'
);
select is(
  public.respond_friend_room_invite(current_setting('test.inv_d')::uuid, true),
  jsonb_build_object('room_id', 'f2000000-0000-4000-8000-000000000003', 'username', 'Dan'),
  'accepting twice returns the same result'
);
reset role;

select is(
  (select count(*) || ':' || bool_and(p.is_online) || ':' || min(i.status)
   from public.players p
   join public.friend_room_invites i on i.id = current_setting('test.inv_d')::uuid
   where p.room_id = 'f2000000-0000-4000-8000-000000000003' and p.user_id = 'f1000000-0000-4000-8000-000000000004'),
  '1:true:accepted',
  'one online seat, invite accepted'
);
select is(
  (select status from public.friend_room_invites where id = 'f5000000-0000-4000-8000-000000000001'),
  'declined',
  'the expired invite is declined'
);

-- Bob already has an (offline) seat in R3 named Bobby.
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000001', true);
select lives_ok(
  $$select public.invite_friend_to_room('f2000000-0000-4000-8000-000000000003', 'f1000000-0000-4000-8000-000000000002')$$,
  'Alice invites Bob'
);
select lives_ok(
  $$select public.invite_friend_to_room('f2000000-0000-4000-8000-000000000003', 'f1000000-0000-4000-8000-000000000007')$$,
  'Alice invites Mo'
);
select lives_ok(
  $$select public.invite_friend_to_room('f2000000-0000-4000-8000-000000000004', 'f1000000-0000-4000-8000-000000000003')$$,
  'Alice invites Cara to the full room'
);
select lives_ok(
  $$select public.invite_friend_to_room('f2000000-0000-4000-8000-000000000003', 'f1000000-0000-4000-8000-000000000004')$$,
  'someone already online in the room is not invited'
);
reset role;

select is(
  (select count(*) from public.friend_room_invites
   where room_id = 'f2000000-0000-4000-8000-000000000003' and invitee_id = 'f1000000-0000-4000-8000-000000000004'
     and status = 'pending'),
  0::bigint,
  'no new invite for an online member'
);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000002","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000002', true);
select is(
  public.respond_friend_room_invite(
    (select (x -> 0 ->> 'id')::uuid from (select public.get_my_room_invites() x) s), true
  ) ->> 'username',
  'Bobby',
  'an existing seat keeps its name'
);

select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000007","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000007', true);
select is(
  public.respond_friend_room_invite(
    (select (x -> 0 ->> 'id')::uuid from (select public.get_my_room_invites() x) s), true
  ) ->> 'username',
  'Player',
  'bad metadata joins under the neutral fallback name'
);
reset role;

select is(
  (select count(*) || ':' || min(id::text) || ':' || bool_and(is_online) || ':' || min(avatar_id)
   from public.players
   where room_id = 'f2000000-0000-4000-8000-000000000003' and user_id = 'f1000000-0000-4000-8000-000000000002'),
  '1:f3000000-0000-4000-8000-000000000032:true:a09',
  'the existing seat and its avatar are kept'
);

-- Full room: join_room refuses and the invite stays as it was.
select set_config('test.inv_full', (
  select id::text from public.friend_room_invites
  where room_id = 'f2000000-0000-4000-8000-000000000004' and invitee_id = 'f1000000-0000-4000-8000-000000000003'
), true);
-- Started room: an old invite.
insert into public.friend_room_invites (id, room_id, inviter_id, invitee_id)
values ('f5000000-0000-4000-8000-000000000002', 'f2000000-0000-4000-8000-000000000005', 'f1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000003');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000003","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000003', true);
select throws_ok(
  format('select public.respond_friend_room_invite(%L, true)', current_setting('test.inv_full')),
  'P0001', 'ROOM_FULL', 'a full room refuses the join'
);
select throws_ok(
  $$select public.respond_friend_room_invite('f5000000-0000-4000-8000-000000000002', true)$$,
  'P0001', 'INVITE_EXPIRED', 'an invite to a started room cannot be accepted'
);
select is(
  (select jsonb_array_length(x) || ':' || (x -> 0 ->> 'room_id') from (select public.get_my_room_invites() x) s),
  '1:f2000000-0000-4000-8000-000000000004',
  'invites to started rooms or already answered are not listed'
);
reset role;

select is(
  (select status || ':' || coalesce(responded_at::text, 'null') from public.friend_room_invites where id = current_setting('test.inv_full')::uuid),
  'pending:null',
  'a failed join leaves the invite unchanged'
);

-- Name conflict in R6: 'ABCDEFGHIJKLMNOPQRST' and 'abcdefghijklmnopqr 2' are taken.
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000002","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000002', true);
select lives_ok(
  $$select public.invite_friend_to_room('f2000000-0000-4000-8000-000000000006', 'f1000000-0000-4000-8000-000000000009')$$,
  'Bob invites Long'
);
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000009","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000009', true);
select is(
  (select (r ->> 'username') || ':' || char_length(r ->> 'username')
   from (select public.respond_friend_room_invite(
     (select (x -> 0 ->> 'id')::uuid from (select public.get_my_room_invites() x) s), true
   ) r) s),
  'Abcdefghijklmnopqr 3:20',
  'a taken name gets the first free suffix within 20 characters, case-insensitively'
);
reset role;

-- ---------------------------------------------------------------------------
-- Names and avatars are live; bad metadata never fails or leaks the email
-- ---------------------------------------------------------------------------

update auth.users
set raw_user_meta_data = '{"display_name":"Alicia","avatar_id":"a05"}'
where id = 'f1000000-0000-4000-8000-000000000001';

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000002","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000002', true);
select ok(
  exists (
    select 1 from jsonb_array_elements(public.get_friends_overview() -> 'friends') f
    where f ->> 'display_name' = 'Alicia' and f ->> 'avatar_id' = 'a05'
  ),
  'a name and avatar change shows in the friends list at once'
);
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000003","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000003', true);
select is(
  public.get_my_room_invites() -> 0 -> 'inviter' ->> 'display_name',
  'Alicia',
  'and on the invite card'
);
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000007","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000007', true);
select is(
  (select (o -> 'me' ->> 'display_name') || ':' || coalesce(o -> 'me' ->> 'avatar_id', 'null')
   from (select public.get_friends_overview() o) s),
  'Player:null',
  'non-string metadata values are ignored'
);
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000008","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000008', true);
select ok(
  (select o -> 'me' ->> 'display_name' = 'Player' and o::text not like '%hidden-email%'
   from (select public.get_friends_overview() o) s),
  'null metadata falls back without using the email'
);
reset role;

select is(
  array[
    private.friend_person('f1000000-0000-4000-8000-000000000001', '"just text"'::jsonb) ->> 'display_name',
    private.friend_person('f1000000-0000-4000-8000-000000000001', '[1,2]'::jsonb) ->> 'display_name',
    private.friend_person('f1000000-0000-4000-8000-000000000001', '{"display_name":" x ","username":"Valid"}'::jsonb) ->> 'display_name',
    private.friend_person('f1000000-0000-4000-8000-000000000001', '{"display_name":"An overly long display name"}'::jsonb) ->> 'display_name',
    private.friend_person('f1000000-0000-4000-8000-000000000001', '{"display_name":"  Sam  ","avatar_id":"a1"}'::jsonb) ->> 'display_name',
    coalesce(private.friend_person('f1000000-0000-4000-8000-000000000001', '{"avatar_id":"a1"}'::jsonb) ->> 'avatar_id', 'null')
  ],
  array['Player', 'Player', 'Valid', 'Player', 'Sam', 'null'],
  'the metadata helper always yields a valid name and a valid or null avatar'
);

-- ---------------------------------------------------------------------------
-- Account deletion keeps the other person
-- ---------------------------------------------------------------------------

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000004","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000004', true);
select lives_ok($$select public.delete_current_account()$$, 'Dan deletes the account');
reset role;

select is(
  (select count(*) from public.profiles where user_id = 'f1000000-0000-4000-8000-000000000004')
  + (select count(*) from public.friendships where 'f1000000-0000-4000-8000-000000000004' in (user_low, user_high))
  + (select count(*) from public.user_blocks where 'f1000000-0000-4000-8000-000000000004' in (blocker_id, blocked_id))
  + (select count(*) from public.friend_room_invites where 'f1000000-0000-4000-8000-000000000004' in (inviter_id, invitee_id)),
  0::bigint,
  'the deleted account''s code, friendships, blocks and invites are gone'
);
select ok(
  exists (select 1 from public.profiles where user_id = 'f1000000-0000-4000-8000-000000000003')
  and exists (select 1 from public.profiles where user_id = 'f1000000-0000-4000-8000-000000000005')
  and exists (select 1 from public.friendships
              where user_low = 'f1000000-0000-4000-8000-000000000001' and user_high = 'f1000000-0000-4000-8000-000000000003'
                and status = 'accepted'),
  'the people on the other side keep their codes and other friendships'
);

-- The guest on the other side of a friendship deletes too.
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"f1000000-0000-4000-8000-000000000003","role":"authenticated","is_anonymous":true}', true);
select set_config('request.jwt.claim.sub', 'f1000000-0000-4000-8000-000000000003', true);
select lives_ok($$select public.delete_current_account()$$, 'Cara deletes the guest account');
reset role;

select ok(
  exists (select 1 from public.profiles where user_id = 'f1000000-0000-4000-8000-000000000001')
  and exists (select 1 from public.friendships
              where user_low = 'f1000000-0000-4000-8000-000000000001' and user_high = 'f1000000-0000-4000-8000-000000000002'
                and status = 'accepted')
  and not exists (select 1 from public.friendships where 'f1000000-0000-4000-8000-000000000003' in (user_low, user_high))
  and not exists (select 1 from public.friend_room_invites where invitee_id = 'f1000000-0000-4000-8000-000000000003'),
  'Alice keeps her code and her friendship with Bob'
);

select * from finish();
rollback;
