begin;

select plan(44);

select has_table('private', 'blocked_terms', 'the dictionary is stored in private');
select ok(
  (select relrowsecurity from pg_class where oid = 'private.blocked_terms'::regclass),
  'the dictionary uses RLS'
);
select ok(
  not exists (
    select 1 from unnest(array['anon', 'authenticated', 'service_role']) as r(role_name)
    where has_table_privilege(r.role_name, 'private.blocked_terms',
      'SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER')
  ),
  'API roles cannot access the dictionary'
);
select ok(
  not exists (
    select 1 from pg_publication_tables where schemaname = 'private' and tablename = 'blocked_terms'
  ),
  'the dictionary stays out of Realtime'
);
select ok(
  not exists (
    select 1
    from unnest(array['anon', 'authenticated']) as r(role_name)
    cross join unnest(array[
      'private.normalize_filter_text(text)', 'private.has_blocked_text(text)',
      'private.available_room_name(uuid,text)', 'private.validate_hint_content()'
    ]) as f(rpc)
    where has_function_privilege(r.role_name, f.rpc, 'EXECUTE')
  ),
  'client roles cannot execute the filtering helpers'
);
select is(
  (select count(*) from pg_proc where oid in (
    'private.normalize_filter_text(text)'::regprocedure,
    'private.has_blocked_text(text)'::regprocedure,
    'private.friend_person(uuid,jsonb)'::regprocedure
  ) and provolatile = 's' and proconfig @> array['search_path=""']),
  3::bigint, 'normalizer and table-reading helpers are stable with an empty search path'
);
select ok(
  not exists (
    select 1 from private.blocked_terms where term <> private.normalize_filter_text(term)
  ), 'every dictionary entry is normalized'
);
select is_empty(
  $$select value from unnest(array[
    'FUCK!', 'fúck', 'fuuuuuck', 'f . u_c-k', 'f u u u c k', U&'f\200Du\200Bc\FEFFk',
    'go_fuck_now', 'شرموطة', 'منيوكة', 'متناك', 'قحبة', 'وبالقحبة', 'فللقحبة',
    'ك س م ك', 'كِـسْمَك', 'فكسمك', 'كس إِمَّك', 'كس أُخْتَك', 'send nudes',
    'nigger', 'raghead', 'wetback',
    'bitch', 'bitches', 'whore', 'slut', 'sluts', 'pussy', 'faggot', 'faggots',
    'nigga', 'niggers', 'dickhead', 'cocksucker', 'blowjob', 'wanker',
    'شرموط', 'شرموطه', 'شراميط', 'قحبه', 'قحاب', 'متناكه', 'متناكين', 'منيوكه',
    'خولات', 'عرص', 'معرص', 'زبي', 'طيز', 'طيزك', 'انيكك', 'هنيكك', 'بنيكك', 'اتناك',
    'ينيكك', 'نيكك', 'مخنث', 'ديوث', 'كسمين امك', 'كس امكم', 'كس ام', 'كسختك',
    'kosomak', 'kosomk', 'kosomen', 'sharmoota', 'sharmouta', 'sharmota', 'khawal',
    '5awal', 'metnak', 'mtnak', 'm3ars'
  ]) as examples(value)
  where not private.has_blocked_text(value)$$,
  'blocks strong abuse and normalized, repeated, spaced and prefixed variants'
);
select is_empty(
  $$select value from unnest(array[
    'مُحَمَّد', 'كريم', 'عبد الله', 'مريم', 'إسماعيل', 'يحيى', 'شيماء',
    'الأهلي جاب جون', 'الزمالك كسب الكاس', 'الكرة كانت أوفسايد',
    'مين الإمبوستر؟', 'دوري أقول تلميح', 'العب الجولة الجاية',
    'يا عم ماشي', 'جامد أوي', 'بص بقى', 'أيوه كده', '😂👩‍👧',
    'class assignment', 'Scunthorpe', 'shiitake', 'fuckingbird', 'shitake',
    'a f u c k z', 'fuck2', 'fucké', 'fuck١', 'كسمكنا', 'كسمت',
    'دخول', 'خوّل', 'خولة', 'معرض', 'عرض', 'بكس', 'نيك', 'طيزة', 'لبوة', 'سكس',
    'كس', 'bullshit', 'يلعن دينك', '3ars'
  ]) as examples(value)
  where private.has_blocked_text(value)$$,
  'allows names, football, gameplay, slang, emoji and harmless substrings'
);
select is(
  private.normalize_filter_text('آ أ إ ٱ ى ي صص أاا١١١ BOOK'),
  'ا ا ا ا ي ي صص ا١١١ book', 'normalizes alef and ya and preserves pairs and repeated digits'
);
select ok(
  not private.has_blocked_text(repeat('x', 500) || ' fuck'),
  'filter input is bounded'
);
select ok(exists (select 1 from public.characters), 'the character catalogue is seeded');
select is_empty(
  $$select name, name_en from public.characters
    where private.has_blocked_text(name) or private.has_blocked_text(name_en)$$,
  'every character name in either language passes the filter'
);
select is(
  private.friend_person('af100000-0000-4000-8000-000000000004', '{"display_name":"f.u.c.k","username":"Mona","avatar_id":"a02"}'), '{"user_id":"af100000-0000-4000-8000-000000000004","display_name":"Player","avatar_id":"a02","frame_id":"plain"}'::jsonb,
  'metadata with a blocked display name uses a neutral name'
);
select is(
  private.friend_person('af100000-0000-4000-8000-000000000004', '{"username":"شرموطة"}') ->> 'display_name', 'Player',
  'the legacy metadata username is also filtered'
);
select is(
  private.friend_person('af100000-0000-4000-8000-000000000004', '{"display_name":"مريم"}') ->> 'display_name', 'مريم',
  'an allowed metadata name is preserved'
);

insert into auth.users (id, instance_id, aud, role, email, encrypted_password, created_at, updated_at)
select ('af100000-0000-4000-8000-00000000000' || n)::uuid,
       '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
       'filter-' || n || '@example.test', '', now(), now()
from generate_series(1, 4) as g(n);
update auth.users set raw_user_meta_data = '{"display_name":"f.u.c.k","avatar_id":"a02"}'
where id = 'af100000-0000-4000-8000-000000000004';

insert into public.rooms (id, host_id, category, max_rounds, max_players, round_duration, current_round, room_code, status, game_mode)
values
  ('af200000-0000-4000-8000-000000000001', 'af100000-0000-4000-8000-000000000001', 'animals', 3, 6, 60, 1, '975901', 'waiting', 'online'),
  ('af200000-0000-4000-8000-000000000002', 'af100000-0000-4000-8000-000000000001', 'animals', 3, 6, 60, 1, '975902', 'waiting', 'online');

insert into public.players (id, room_id, user_id, username, is_host, is_online)
values
  ('af300000-0000-4000-8000-000000000001', 'af200000-0000-4000-8000-000000000001', 'af100000-0000-4000-8000-000000000001', 'Karim', true, true),
  ('af300000-0000-4000-8000-000000000002', 'af200000-0000-4000-8000-000000000001', 'af100000-0000-4000-8000-000000000002', 'Ali', false, true),
  ('af300000-0000-4000-8000-000000000003', 'af200000-0000-4000-8000-000000000001', 'af100000-0000-4000-8000-000000000003', 'Mona', false, true),
  ('af300000-0000-4000-8000-000000000004', 'af200000-0000-4000-8000-000000000001', 'af100000-0000-4000-8000-000000000004', 'Salma', false, true),
  ('af300000-0000-4000-8000-000000000005', 'af200000-0000-4000-8000-000000000002', 'af100000-0000-4000-8000-000000000001', 'Karim', true, true),
  ('af300000-0000-4000-8000-000000000006', 'af200000-0000-4000-8000-000000000002', 'af100000-0000-4000-8000-000000000002', 'Ahmed', false, true);

-- Simulate names and a hint written before this migration.
alter table public.players disable trigger trigger_validate_player_username;
update public.players set username = 'fuck' where id = 'af300000-0000-4000-8000-000000000006';
alter table public.players enable trigger trigger_validate_player_username;
select lives_ok(
  $$update public.players set username = username where id = 'af300000-0000-4000-8000-000000000006'$$,
  'an unchanged legacy username still updates'
);

update public.rooms set status = 'active' where id = 'af200000-0000-4000-8000-000000000001';
update public.rooms set status = 'finished' where id = 'af200000-0000-4000-8000-000000000002';
insert into public.rounds (id, room_id, imposter_player_id, character_id, round_number, phase, phase_end_time)
values ('af400000-0000-4000-8000-000000000001', 'af200000-0000-4000-8000-000000000001', 'af300000-0000-4000-8000-000000000002', (select id from public.characters limit 1), 1, 'hints', '2099-01-01');

set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', 'af100000-0000-4000-8000-000000000001', true);
select throws_ok(
  $$select public.create_room('af200000-0000-4000-8000-000000000003', 'animals', 3, 6, 60, 'online', 'fuck')$$,
  '22023', 'INVALID_USERNAME', 'creating Online refuses a typed host name'
);
select throws_ok(
  $$select public.create_room('af200000-0000-4000-8000-000000000003', 'animals', 3, 6, 60, 'local', 'Karim', array['Salma', 'fuck', 'Mona'])$$,
  '22023', 'INVALID_USERNAME', 'creating Shared-Device refuses a typed local seat name'
);
select throws_ok(
  $$select public.join_room('975902', 'fuck')$$,
  'P0001', 'ROOM_ALREADY_STARTED', 'the join still checks the destination status'
);
select throws_ok(
  $$select public.create_rematch('af200000-0000-4000-8000-000000000002', 'af200000-0000-4000-8000-000000000004', 'animals', 3, 6, 60, 'fuck')$$,
  '22023', 'INVALID_USERNAME', 'rematch refuses a typed host name'
);
select is(
  public.create_rematch('af200000-0000-4000-8000-000000000002', 'af200000-0000-4000-8000-000000000004', 'animals', 3, 6, 60, 'Player') -> 'room' ->> 'id', 'af200000-0000-4000-8000-000000000004',
  'a rematch can copy a newly blocked past player name'
);
select throws_ok(
  $$select public.create_cup('شرموطة')$$,
  'P0001', 'INVALID_CUP_NAME', 'cup creation refuses a blocked name'
);
select throws_ok(
  $$select public.send_chat_message('af200000-0000-4000-8000-000000000001', 'af400000-0000-4000-8000-000000000001', 'fuck' || repeat('x', 500))$$,
  '22023', 'INVALID_CHAT_CONTENT', 'chat length validation comes first'
);
select throws_ok(
  $$select public.send_chat_message(null, null, 'f_u_c_k')$$,
  '22023', 'CONTENT_NOT_ALLOWED', 'chat filters before room and round lookups'
);
select throws_ok(
  $$insert into public.hints (round_id, player_id, content) values ('af400000-0000-4000-8000-000000000001', 'af300000-0000-4000-8000-000000000001', 'f_u_c_k')$$,
  '22023', 'CONTENT_NOT_ALLOWED', 'a regular player cannot insert a blocked hint'
);
select throws_ok(
  $$insert into public.hints (round_id, player_id, content) values ('af400000-0000-4000-8000-000000000001', 'af300000-0000-4000-8000-000000000001', 'fuck ' || repeat('x', 200))$$,
  '23514', null, 'hint length validation takes precedence'
);
select lives_ok(
  $$insert into public.hints (round_id, player_id, content) values ('af400000-0000-4000-8000-000000000001', 'af300000-0000-4000-8000-000000000001', 'تلميح صغير 😂')$$,
  'an allowed hint can be inserted'
);
select throws_ok(
  $$update public.hints set content = 'fuck' where round_id = 'af400000-0000-4000-8000-000000000001' and player_id = 'af300000-0000-4000-8000-000000000001'$$,
  '22023', 'CONTENT_NOT_ALLOWED', 'a changed hint is filtered'
);
select set_config('request.jwt.claim.sub', 'af100000-0000-4000-8000-000000000002', true);
select throws_ok(
  $$insert into public.hints (round_id, player_id, content) values ('af400000-0000-4000-8000-000000000001', 'af300000-0000-4000-8000-000000000002', 'f_u_c_k')$$,
  '22023', 'CONTENT_NOT_ALLOWED', 'the imposter gets the same hint refusal'
);
reset role;

update public.rooms set room_code = '975904' where id = 'af200000-0000-4000-8000-000000000004';
alter table public.hints disable trigger trigger_filter_hint_content;
insert into public.hints (id, round_id, player_id, content) values ('af600000-0000-4000-8000-000000000001', 'af400000-0000-4000-8000-000000000001', 'af300000-0000-4000-8000-000000000002', 'fuck');
alter table public.hints enable trigger trigger_filter_hint_content;
select lives_ok(
  $$update public.hints set content = content where id = 'af600000-0000-4000-8000-000000000001'$$,
  'an unchanged legacy hint stays valid'
);
set local role service_role;
select throws_ok(
  $$update public.hints set content = 'shit' where id = 'af600000-0000-4000-8000-000000000001'$$,
  '22023', 'CONTENT_NOT_ALLOWED', 'the service role gets the same hint refusal'
);
reset role;

alter table public.cups disable trigger trigger_validate_cup_name;
insert into public.cups (id, name, code, created_by, created_at, ends_at)
values ('af700000-0000-4000-8000-000000000001', 'fuck', 'TFCUPXYZ', 'af100000-0000-4000-8000-000000000001', now(), now() + interval '336 hours');
alter table public.cups enable trigger trigger_validate_cup_name;
select lives_ok(
  $$update public.cups set name = name where id = 'af700000-0000-4000-8000-000000000001'$$,
  'an unchanged legacy cup name stays valid'
);
select throws_ok(
  $$update public.cups set name = 'قحبة' where id = 'af700000-0000-4000-8000-000000000001'$$,
  'P0001', 'INVALID_CUP_NAME', 'cup updates refuse a new blocked name'
);

select is(
  (select username from public.room_invites where room_id = 'af200000-0000-4000-8000-000000000004' and user_id = 'af100000-0000-4000-8000-000000000002'), 'Player',
  'the new rematch invite stores a neutral name'
);
insert into public.room_invites (room_id, previous_room_id, user_id, username)
values ('af200000-0000-4000-8000-000000000004', 'af200000-0000-4000-8000-000000000002', 'af100000-0000-4000-8000-000000000003', 'fuck');
insert into public.friendships (user_low, user_high, requested_by, status, responded_at)
values ('af100000-0000-4000-8000-000000000001', 'af100000-0000-4000-8000-000000000004', 'af100000-0000-4000-8000-000000000001', 'accepted', now());
insert into public.friend_room_invites (id, room_id, inviter_id, invitee_id)
values ('af500000-0000-4000-8000-000000000001', 'af200000-0000-4000-8000-000000000004', 'af100000-0000-4000-8000-000000000001', 'af100000-0000-4000-8000-000000000004');

set local role authenticated;
select set_config('request.jwt.claim.sub', 'af100000-0000-4000-8000-000000000002', true);
select throws_ok(
  $$select public.join_room('975904', 'fuck')$$,
  '22023', 'INVALID_USERNAME', 'an Online join refuses typed abuse'
);
select is(
  public.respond_rematch_invite('af200000-0000-4000-8000-000000000004', true) -> 'player' ->> 'username', 'Player 2',
  'the copied fallback avoids the host name'
);
select throws_ok(
  $$select public.join_room('975904', 'fuck')$$,
  '22023', 'INVALID_USERNAME', 'an Online rejoin refuses a changed blocked name'
);
select set_config('request.jwt.claim.sub', 'af100000-0000-4000-8000-000000000003', true);
select is(
  public.respond_rematch_invite('af200000-0000-4000-8000-000000000004', true) -> 'player' ->> 'username', 'Player 3',
  'an invite written before filtering also gets a unique fallback'
);
select set_config('request.jwt.claim.sub', 'af100000-0000-4000-8000-000000000004', true);
select is(
  public.respond_friend_room_invite('af500000-0000-4000-8000-000000000001', true) ->> 'username', 'Player 4',
  'a friend invite uses a unique fallback for blocked metadata'
);
select set_config('request.jwt.claim.sub', 'af100000-0000-4000-8000-000000000001', true);

select public.send_chat_message('af200000-0000-4000-8000-000000000001', 'af400000-0000-4000-8000-000000000001', 'كرة حلوة 😂');
select public.send_chat_message('af200000-0000-4000-8000-000000000001', 'af400000-0000-4000-8000-000000000001', 'pass ' || n) from generate_series(1, 4) as g(n);
select throws_ok(
  $$select public.send_chat_message('af200000-0000-4000-8000-000000000001', 'af400000-0000-4000-8000-000000000001', 'shit')$$,
  '22023', 'CONTENT_NOT_ALLOWED', 'blocked chat is refused even at the rate limit'
);
select throws_ok(
  $$select public.send_chat_message('af200000-0000-4000-8000-000000000001', 'af400000-0000-4000-8000-000000000001', 'one more')$$,
  'P0001', 'CHAT_RATE_LIMITED', 'the sixth allowed chat still hits the rate limit'
);
select is(
  public.send_chat_message('af200000-0000-4000-8000-000000000001', 'af400000-0000-4000-8000-000000000001', 'كرة حلوة 😂') ->> 'id', (select id::text from public.messages where round_id = 'af400000-0000-4000-8000-000000000001' and content = 'كرة حلوة 😂'),
  'a resend at the limit returns its existing message'
);
reset role;
select is(
  (select count(*) from public.messages where round_id = 'af400000-0000-4000-8000-000000000001'), 5::bigint,
  'blocked sends and resends do not add message rows'
);

select * from finish();
rollback;
