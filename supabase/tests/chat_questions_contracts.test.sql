begin;

select plan(29);

-- 1. Signatures, grants and schema.
select hasnt_function(
  'public', 'send_chat_message', array['uuid', 'uuid', 'text'],
  'old 3-argument send_chat_message signature is dropped'
);
select has_function(
  'public', 'send_chat_message', array['uuid', 'uuid', 'text', 'uuid', 'uuid'],
  'send_chat_message takes the optional question and reply targets'
);
select ok(
  has_function_privilege('authenticated', 'public.send_chat_message(uuid,uuid,text,uuid,uuid)', 'EXECUTE')
  and has_function_privilege('authenticated', 'public.list_chat_messages(uuid,uuid,timestamp with time zone,uuid,integer)', 'EXECUTE'),
  'authenticated can execute both chat RPCs'
);
select ok(
  not has_function_privilege('anon', 'public.send_chat_message(uuid,uuid,text,uuid,uuid)', 'EXECUTE')
  and not has_function_privilege('anon', 'public.list_chat_messages(uuid,uuid,timestamp with time zone,uuid,integer)', 'EXECUTE'),
  'anon cannot execute either chat RPC'
);
select has_column('public', 'messages', 'asked_player_id', 'messages.asked_player_id exists');
select has_column('public', 'messages', 'reply_to_id', 'messages.reply_to_id exists');
select ok(
  exists (
    select 1 from pg_indexes
    where schemaname = 'public' and tablename = 'messages'
      and indexdef like '%(reply_to_id)%'
  ),
  'messages.reply_to_id is indexed'
);

-- 2. Fixtures. Round one has Host, Two and Three; Four joins afterwards and is
--    only in round two.
insert into auth.users (id, instance_id, aud, role, email, encrypted_password, created_at, updated_at)
values
  ('c8100000-0000-4000-8000-000000000001', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'cq-host@example.test', '', now(), now()),
  ('c8100000-0000-4000-8000-000000000002', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'cq-two@example.test', '', now(), now()),
  ('c8100000-0000-4000-8000-000000000003', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'cq-three@example.test', '', now(), now()),
  ('c8100000-0000-4000-8000-000000000004', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'cq-four@example.test', '', now(), now()),
  ('c8100000-0000-4000-8000-000000000099', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'cq-outsider@example.test', '', now(), now());

insert into public.rooms (id, host_id, category, max_rounds, max_players, round_duration, current_round, room_code, status, game_mode)
values ('c8200000-0000-4000-8000-000000000001', 'c8100000-0000-4000-8000-000000000001', 'animals', 3, 6, 60, 2, '981001', 'waiting', 'online');

insert into public.players (id, room_id, user_id, username, is_host, is_online, created_at)
values
  ('c8300000-0000-4000-8000-000000000001', 'c8200000-0000-4000-8000-000000000001', 'c8100000-0000-4000-8000-000000000001', 'Host', true, true, '2026-01-01'),
  ('c8300000-0000-4000-8000-000000000002', 'c8200000-0000-4000-8000-000000000001', 'c8100000-0000-4000-8000-000000000002', 'Two', false, true, '2026-01-02'),
  ('c8300000-0000-4000-8000-000000000003', 'c8200000-0000-4000-8000-000000000001', 'c8100000-0000-4000-8000-000000000003', 'Three', false, true, '2026-01-03');

insert into public.rounds (id, room_id, imposter_player_id, character_id, round_number, phase, phase_end_time)
values ('c8400000-0000-4000-8000-000000000001', 'c8200000-0000-4000-8000-000000000001', 'c8300000-0000-4000-8000-000000000002', 'a5e643a0-c555-43cd-b4b0-77c0825a6f91', 1, 'hints', '2099-01-01');

insert into public.players (id, room_id, user_id, username, is_host, is_online, created_at)
values ('c8300000-0000-4000-8000-000000000004', 'c8200000-0000-4000-8000-000000000001', 'c8100000-0000-4000-8000-000000000004', 'Four', false, true, '2026-01-04');

insert into public.rounds (id, room_id, imposter_player_id, character_id, round_number, phase, phase_end_time)
values ('c8400000-0000-4000-8000-000000000002', 'c8200000-0000-4000-8000-000000000001', 'c8300000-0000-4000-8000-000000000003', 'a5e643a0-c555-43cd-b4b0-77c0825a6f91', 2, 'hints', '2099-01-01');

select throws_ok(
  $$insert into public.messages (room_id, round_id, player_id, content, asked_player_id, reply_to_id)
    values ('c8200000-0000-4000-8000-000000000001', 'c8400000-0000-4000-8000-000000000001',
            'c8300000-0000-4000-8000-000000000001', 'both', 'c8300000-0000-4000-8000-000000000002',
            gen_random_uuid())$$,
  '23514',
  null,
  'a message cannot both ask and reply'
);

-- 3. Host: old call, asking, and invalid targets.
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"c8100000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'c8100000-0000-4000-8000-000000000001', true);
select set_config('request.jwt.claim.role', 'authenticated', true);

create temp table cq_plain as
select public.send_chat_message(
  p_room_id => 'c8200000-0000-4000-8000-000000000001',
  p_round_id => 'c8400000-0000-4000-8000-000000000001',
  p_content => 'plain hello'
) as msg;
select is(
  (select msg->>'content' = 'plain hello'
      and msg->>'player_id' = 'c8300000-0000-4000-8000-000000000001'
      and msg ? 'asked_player_id' and msg->>'asked_player_id' is null
      and msg ? 'reply_to_id' and msg->>'reply_to_id' is null
   from cq_plain),
  true,
  'old named 3-argument call still sends a plain message'
);

create temp table cq_question as
select public.send_chat_message(
  'c8200000-0000-4000-8000-000000000001',
  'c8400000-0000-4000-8000-000000000001',
  'Two, is it big?',
  'c8300000-0000-4000-8000-000000000002'
) as msg;
select is(
  (select (msg->>'asked_player_id')::uuid from cq_question),
  'c8300000-0000-4000-8000-000000000002'::uuid,
  'asking returns asked_player_id'
);
select is(
  (select m.asked_player_id from public.messages m where m.id = (select (msg->>'id')::uuid from cq_question)),
  'c8300000-0000-4000-8000-000000000002'::uuid,
  'question row stores asked_player_id'
);
select throws_ok(
  $$select public.send_chat_message('c8200000-0000-4000-8000-000000000001', 'c8400000-0000-4000-8000-000000000001', 'again?', 'c8300000-0000-4000-8000-000000000002')$$,
  'P0001',
  'CHAT_RATE_LIMITED',
  'the same sender cannot ask the same player twice within ten seconds'
);
select lives_ok(
  $$select public.send_chat_message('c8200000-0000-4000-8000-000000000001', 'c8400000-0000-4000-8000-000000000001', 'Three, is it big?', 'c8300000-0000-4000-8000-000000000003')$$,
  'the cooldown is per asked player'
);
select throws_ok(
  $$select public.send_chat_message('c8200000-0000-4000-8000-000000000001', 'c8400000-0000-4000-8000-000000000001', 'me?', 'c8300000-0000-4000-8000-000000000001')$$,
  '42501',
  'INVALID_CHAT_TARGET',
  'a player cannot ask themself'
);
select throws_ok(
  $$select public.send_chat_message('c8200000-0000-4000-8000-000000000001', 'c8400000-0000-4000-8000-000000000001', 'Four?', 'c8300000-0000-4000-8000-000000000004')$$,
  '42501',
  'INVALID_CHAT_TARGET',
  'a room member who is not in the round cannot be asked'
);
select throws_ok(
  $$select public.send_chat_message(
      'c8200000-0000-4000-8000-000000000001', 'c8400000-0000-4000-8000-000000000001', 'both',
      'c8300000-0000-4000-8000-000000000003', (select (msg->>'id')::uuid from cq_plain))$$,
  '42501',
  'INVALID_CHAT_TARGET',
  'asking and replying at once is rejected'
);
select throws_ok(
  $$select public.send_chat_message(
      'c8200000-0000-4000-8000-000000000001', 'c8400000-0000-4000-8000-000000000001', 'not mine',
      null, (select (msg->>'id')::uuid from cq_question))$$,
  '42501',
  'INVALID_CHAT_TARGET',
  'a player cannot answer a question asked to someone else'
);

-- 4. Outsider.
select set_config('request.jwt.claims', '{"sub":"c8100000-0000-4000-8000-000000000099","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'c8100000-0000-4000-8000-000000000099', true);
select throws_ok(
  $$select public.send_chat_message('c8200000-0000-4000-8000-000000000001', 'c8400000-0000-4000-8000-000000000001', 'hi', 'c8300000-0000-4000-8000-000000000002')$$,
  '42501',
  'ROOM_PARTICIPANT_REQUIRED',
  'an outsider cannot ask a question'
);

-- 5. Two answers.
select set_config('request.jwt.claims', '{"sub":"c8100000-0000-4000-8000-000000000002","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'c8100000-0000-4000-8000-000000000002', true);
create temp table cq_reply as
select public.send_chat_message(
  p_room_id => 'c8200000-0000-4000-8000-000000000001',
  p_round_id => 'c8400000-0000-4000-8000-000000000001',
  p_content => 'Yes, quite big',
  p_reply_to_id => (select (msg->>'id')::uuid from cq_question)
) as msg;
select is(
  (select (msg->>'reply_to_id')::uuid from cq_reply),
  (select (msg->>'id')::uuid from cq_question),
  'the asked player can answer and gets reply_to_id back'
);
select throws_ok(
  $$select public.send_chat_message(
      'c8200000-0000-4000-8000-000000000001', 'c8400000-0000-4000-8000-000000000002', 'wrong round',
      null, (select (msg->>'id')::uuid from cq_question))$$,
  '42501',
  'INVALID_CHAT_TARGET',
  'a question from another round cannot be answered'
);
select throws_ok(
  $$select public.send_chat_message(
      'c8200000-0000-4000-8000-000000000001', 'c8400000-0000-4000-8000-000000000001', 'not a question',
      null, (select (msg->>'id')::uuid from cq_plain))$$,
  '42501',
  'INVALID_CHAT_TARGET',
  'a plain message cannot be answered'
);
reset role;

-- 6. The ask cooldown expires.
update public.messages
set created_at = now() - interval '11 seconds'
where player_id = 'c8300000-0000-4000-8000-000000000001';

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"c8100000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'c8100000-0000-4000-8000-000000000001', true);
select lives_ok(
  $$select public.send_chat_message('c8200000-0000-4000-8000-000000000001', 'c8400000-0000-4000-8000-000000000001', 'Two, is it grey?', 'c8300000-0000-4000-8000-000000000002')$$,
  'the same player can be asked again after ten seconds'
);

-- 7. Listing: muted senders stay hidden; the new columns are returned.
select set_config('request.jwt.claims', '{"sub":"c8100000-0000-4000-8000-000000000003","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'c8100000-0000-4000-8000-000000000003', true);
select public.set_player_muted('c8200000-0000-4000-8000-000000000001', 'c8300000-0000-4000-8000-000000000001', true);
select is(
  (select count(*) from public.list_chat_messages('c8200000-0000-4000-8000-000000000001', 'c8400000-0000-4000-8000-000000000001')
   where player_id = 'c8300000-0000-4000-8000-000000000001'),
  0::bigint,
  'a muted sender''s questions are hidden from the muting viewer'
);
select is(
  (select count(*) from public.list_chat_messages('c8200000-0000-4000-8000-000000000001', 'c8400000-0000-4000-8000-000000000001')
   where reply_to_id = (select (msg->>'id')::uuid from cq_question) and asked_player_id is null),
  1::bigint,
  'list returns reply_to_id on answers'
);

select set_config('request.jwt.claims', '{"sub":"c8100000-0000-4000-8000-000000000002","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'c8100000-0000-4000-8000-000000000002', true);
select is(
  (select count(*) from public.list_chat_messages('c8200000-0000-4000-8000-000000000001', 'c8400000-0000-4000-8000-000000000001')
   where asked_player_id = 'c8300000-0000-4000-8000-000000000002' and reply_to_id is null),
  2::bigint,
  'list returns asked_player_id on questions'
);
reset role;

-- 8. Voting phase: no questions or answers, plain chat unchanged.
update public.rounds set phase = 'voting' where id = 'c8400000-0000-4000-8000-000000000001';

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"c8100000-0000-4000-8000-000000000003","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'c8100000-0000-4000-8000-000000000003', true);
select throws_ok(
  $$select public.send_chat_message('c8200000-0000-4000-8000-000000000001', 'c8400000-0000-4000-8000-000000000001', 'Two?', 'c8300000-0000-4000-8000-000000000002')$$,
  '42501',
  'INVALID_CHAT_TARGET',
  'questions are rejected during voting'
);
select lives_ok(
  $$select public.send_chat_message('c8200000-0000-4000-8000-000000000001', 'c8400000-0000-4000-8000-000000000001', 'vote now')$$,
  'plain chat still works during voting'
);

select set_config('request.jwt.claims', '{"sub":"c8100000-0000-4000-8000-000000000002","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', 'c8100000-0000-4000-8000-000000000002', true);
select throws_ok(
  $$select public.send_chat_message(
      'c8200000-0000-4000-8000-000000000001', 'c8400000-0000-4000-8000-000000000001', 'late answer',
      null, (select (msg->>'id')::uuid from cq_question))$$,
  '42501',
  'INVALID_CHAT_TARGET',
  'answers are rejected during voting'
);
reset role;

-- 9. Deleting a question clears reply_to_id without tripping the check.
--    (The cq_* temp tables belong to authenticated, so match by content.)
delete from public.messages
where room_id = 'c8200000-0000-4000-8000-000000000001' and content = 'Two, is it big?';
select is(
  (select m.reply_to_id is null from public.messages m
   where m.room_id = 'c8200000-0000-4000-8000-000000000001' and m.content = 'Yes, quite big'),
  true,
  'deleting a question sets the answer''s reply_to_id to null'
);

select * from finish();
rollback;
