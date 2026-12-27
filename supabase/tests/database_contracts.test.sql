begin;
select plan(48);

select has_table('public', 'rooms', 'rooms table exists');
select has_table('public', 'players', 'players table exists');
select has_table('public', 'rounds', 'rounds table exists');
select has_table('public', 'hints', 'hints table exists');
select has_table('public', 'votes', 'votes table exists');
select has_table('public', 'messages', 'messages table exists');
select has_table('public', 'characters', 'characters table exists');
select has_table('public', 'categories', 'categories table exists');
select has_table('public', 'round_revisions', 'safe round revision table exists');
select has_table('public', 'round_participants', 'round participant snapshot table exists');

select has_function('public', 'create_room', 'create_room RPC exists');
select has_function('public', 'find_joinable_room', 'find_joinable_room RPC exists');
select has_function('public', 'join_room', 'join_room RPC exists');
select has_function('public', 'start_game', 'start_game RPC exists');
select has_function('public', 'get_current_round_id', 'get_current_round_id RPC exists');
select has_function('public', 'get_round_for_player_v2', 'secure round snapshot RPC exists');
select has_function('public', 'get_local_role_reveal_bundle', 'shared-device reveal RPC exists');
select has_function('public', 'get_vote_state', 'vote state RPC exists');
select has_function('public', 'advance_to_voting', 'advance_to_voting RPC exists');
select has_function('public', 'finalize_voting', 'finalize_voting RPC exists');
select has_function('public', 'create_next_round', 'create_next_round RPC exists');
select has_function('public', 'finish_game', 'finish_game RPC exists');
select has_function('public', 'extend_local_role_reveal', 'shared-device timer RPC exists');
select has_function('public', 'mark_stale_players_offline', 'presence cleanup RPC exists');
select has_function('public', 'reconcile_room_after_presence_change', 'room reconciliation RPC exists');
select has_function('public', 'get_server_time', 'server time RPC exists');
select has_function('public', 'accept_terms', array['integer'], 'rules acceptance RPC exists');
select has_function('public', 'get_my_terms_version', array[]::text[], 'rules version RPC exists');
select has_function(
  'public', 'mark_stale_players_offline', array['integer'],
  'global stale-player compatibility overload exists'
);
select has_function(
  'public', 'mark_stale_players_offline', array['uuid', 'integer'],
  'room-scoped stale-player overload exists'
);

select is(
  (select count(*)::bigint from pg_policies
   where schemaname = 'public' and tablename = 'rounds'
     and policyname = 'Room members can view rounds legacy'),
  0::bigint,
  'legacy broad round read policy is absent'
);
select ok(
  exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'rounds'
      and policyname = 'Round participants can view completed rounds'
      and cmd = 'SELECT'
      and qual like '%can_view_completed_round%'
  ),
  'raw round reads are restricted to completed rounds'
);
select is(
  (select count(*)::bigint from pg_policies
   where schemaname = 'public' and tablename = 'votes'
     and policyname = 'Anyone can view votes'),
  0::bigint,
  'broad vote read policy is absent'
);
select ok(
  exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'votes'
      and policyname = 'Participants can view authorized votes'
      and cmd = 'SELECT'
      and qual like '%can_view_vote_row%'
  ),
  'raw vote reads preserve own-vote and results visibility'
);

select is(
  (select count(*)::bigint from pg_policies
   where schemaname = 'public'
     and policyname in (
       'Anyone can create room', 'Anyone can join as player',
       'Only host can manage rounds', 'Only host can modify rounds',
       'Only host can delete rounds', 'Only host can update room'
     )),
  0::bigint,
  'open create/join and host direct-write policies stay dropped'
);
select is(
  (select count(*)::bigint from pg_policies
   where schemaname = 'public'
     and tablename in ('players', 'rooms', 'hints')
     and cmd = 'SELECT'
     and qual = 'true'),
  0::bigint,
  'players, rooms and hints have no unconditional SELECT policy'
);

select ok(
  has_function_privilege('authenticated', 'public.create_room(uuid,text,integer,integer,integer,text,text,text[],text,text[])', 'EXECUTE'),
  'authenticated can execute create_room'
);
select ok(
  has_function_privilege('anon', 'public.get_server_time()', 'EXECUTE'),
  'anon can execute get_server_time'
);
select ok(
  not has_function_privilege('anon', 'public.get_round_for_player_v2(uuid)', 'EXECUTE'),
  'anon cannot execute secure round snapshot RPC'
);
select ok(
  exists (
    select 1
    from pg_constraint c
    join pg_class t on t.oid = c.conrelid
    join pg_namespace n on n.oid = t.relnamespace
    where n.nspname = 'public'
      and t.relname = 'players'
      and c.contype = 'u'
      and pg_get_constraintdef(c.oid) = 'UNIQUE (room_id, username)'
  ),
  'display names are unique within a room'
);
select ok(
  not exists (
    select 1
    from pg_constraint c
    join pg_class t on t.oid = c.conrelid
    join pg_namespace n on n.oid = t.relnamespace
    where n.nspname = 'public'
      and t.relname = 'players'
      and c.contype = 'u'
      and pg_get_constraintdef(c.oid) = 'UNIQUE (username)'
  ),
  'display names are not globally unique account identifiers'
);
select is(
  (
    select array_agg(c.relname order by c.relname)
    from pg_publication_tables ppt
    join pg_class c on c.relname = ppt.tablename
    join pg_namespace n on n.oid = c.relnamespace
      and n.nspname = ppt.schemaname
    where ppt.pubname = 'supabase_realtime'
      and ppt.schemaname = 'public'
  ),
  array[
    'friend_room_invites', 'messages', 'players', 'room_invites', 'rooms', 'round_revisions'
  ]::name[],
  'Realtime publication holds exactly the tables the app listens to'
);

select has_table('private', 'player_rewards', 'earned rewards are stored privately');
select has_table('private', 'player_looks', 'equipped looks are stored privately');
select has_column('public', 'players', 'frame_id', 'player rows carry a frame snapshot');
select has_function('public', 'get_my_rewards', array[]::text[], 'rewards snapshot RPC exists');
select has_function('public', 'set_my_frame', array['text'], 'frame selection RPC exists');
select has_function('public', 'set_my_flame', array['boolean', 'text'], 'Flame selection RPC exists');

select * from finish();
rollback;
