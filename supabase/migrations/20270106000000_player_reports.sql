create table private.player_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid references auth.users(id) on delete set null,
  reported_id uuid not null references auth.users(id) on delete cascade,
  room_id uuid not null,
  message_id uuid,
  reported_name text not null,
  message_text text,
  legacy_reason text,
  category text not null check (category in ('abuse', 'harassment', 'name', 'spam', 'other')),
  status text not null default 'open' check (status in ('open', 'dismissed', 'actioned', 'reviewed')),
  created_at timestamptz not null default now(),
  reviewed_at timestamptz
);

create unique index player_reports_unique_player
  on private.player_reports (reporter_id, reported_id, room_id) where message_id is null;
create unique index player_reports_unique_message
  on private.player_reports (reporter_id, message_id) where message_id is not null;
create index player_reports_reporter_created on private.player_reports (reporter_id, created_at);
create index player_reports_reported on private.player_reports (reported_id);
create index player_reports_open_created
  on private.player_reports (created_at desc, id desc) where status = 'open';
create index player_reports_retention on private.player_reports (created_at, id);

create table private.account_suspensions (
  user_id uuid primary key references auth.users(id) on delete cascade,
  suspended_until timestamptz not null,
  reason text not null
);

create table private.rematch_invite_origins (
  room_id uuid not null,
  user_id uuid not null,
  inviter_id uuid not null references auth.users(id) on delete cascade,
  primary key (room_id, user_id),
  foreign key (room_id, user_id) references public.room_invites(room_id, user_id) on delete cascade
);
create index rematch_invite_origins_inviter on private.rematch_invite_origins (inviter_id);

alter table private.player_reports enable row level security;
alter table private.account_suspensions enable row level security;
alter table private.rematch_invite_origins enable row level security;

-- Existing invites came from the host of the finished source room.
insert into private.rematch_invite_origins (room_id, user_id, inviter_id)
select i.room_id, i.user_id, r.host_id
from public.room_invites i
join public.rooms r on r.id = i.previous_room_id
join auth.users u on u.id = r.host_id;

-- Keep the old relation empty for compatibility with the existing schema chain.
create function private.migrate_legacy_message_reports()
returns void
language plpgsql
set search_path = ''
as $function$
begin
  lock table public.message_reports in access exclusive mode;
  insert into private.player_reports (
    id, reporter_id, reported_id, room_id, message_id, reported_name, message_text,
    legacy_reason, category, status, created_at, reviewed_at
  )
  select mr.id, reporter.id, reported.id, m.room_id, m.id, sender.username,
         m.content, mr.reason, 'other', mr.status, mr.created_at, mr.reviewed_at
  from public.message_reports mr
  join public.messages m on m.id = mr.message_id
  join public.players sender on sender.id = m.player_id
  join auth.users reported on reported.id = sender.user_id
  join public.players seat on seat.id = mr.reporter_player_id
  left join auth.users reporter on reporter.id = seat.user_id
  order by mr.created_at, mr.id
  on conflict (reporter_id, message_id) where message_id is not null do nothing;
  delete from public.message_reports;
end;
$function$;

revoke all on function private.migrate_legacy_message_reports() from public, anon, authenticated, service_role;
select private.migrate_legacy_message_reports();
revoke all on table public.message_reports from public, anon, authenticated, service_role;

create view private.open_player_reports as
select r.*, counts.open_reporter_count
from private.player_reports r
join (
  select reported_id, count(distinct reporter_id) as open_reporter_count
  from private.player_reports
  where status = 'open'
  group by reported_id
) counts using (reported_id)
where r.status = 'open'
order by r.created_at desc, r.id desc;

create function private.suspend_account(p_user_id uuid, p_until timestamptz, p_reason text)
returns void
language plpgsql
set search_path = ''
as $function$
begin
  if p_until is null or p_until <= clock_timestamp() or not isfinite(p_until) then
    raise exception using errcode = '22023', message = 'INVALID_SUSPENSION_EXPIRY';
  end if;
  if nullif(btrim(p_reason), '') is null then
    raise exception using errcode = '22023', message = 'INVALID_SUSPENSION_REASON';
  end if;

  insert into private.account_suspensions (user_id, suspended_until, reason)
  values (p_user_id, p_until, btrim(p_reason))
  on conflict (user_id) do update
  set suspended_until = excluded.suspended_until, reason = excluded.reason;
end;
$function$;

create function private.lift_suspension(p_user_id uuid)
returns void
language sql
set search_path = ''
as $function$
  delete from private.account_suspensions where user_id = p_user_id;
$function$;

create function private.close_report(p_report_id uuid, p_status text)
returns void
language plpgsql
set search_path = ''
as $function$
begin
  if p_status is null or p_status not in ('dismissed', 'actioned', 'reviewed') then
    raise exception using errcode = '22023', message = 'INVALID_REPORT_STATUS';
  end if;

  update private.player_reports
  set status = p_status, reviewed_at = now()
  where id = p_report_id and status = 'open';

  if not found then
    raise exception using errcode = 'P0002', message = 'OPEN_REPORT_NOT_FOUND';
  end if;
end;
$function$;

create function private.purge_moderation_data()
returns void
language sql
set search_path = ''
as $function$
  delete from private.player_reports where created_at < now() - interval '90 days';
  delete from private.account_suspensions where suspended_until <= now();
$function$;

create function private.assert_not_suspended(p_user_id uuid)
returns void
language plpgsql
set search_path = ''
as $function$
begin
  if exists (
    select 1 from private.account_suspensions s
    where s.user_id = p_user_id and s.suspended_until > clock_timestamp()
  ) then
    raise exception using errcode = 'P0001', message = 'ACCOUNT_SUSPENDED';
  end if;
end;
$function$;

create function private.guard_suspended_player()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
begin
  if exists (
    select 1 from public.rooms r
    where r.id = new.room_id and r.game_mode = 'online'
      and (tg_op = 'INSERT' or r.status = 'waiting')
  ) then
    perform private.assert_not_suspended(new.user_id);
  end if;
  return new;
end;
$function$;

create trigger guard_suspended_player_insert
before insert on public.players
for each row execute function private.guard_suspended_player();

-- Clients can also reconnect an existing waiting seat through a presence update.
create trigger guard_suspended_player_reentry
before update of is_online on public.players
for each row when (old.is_online is not true and new.is_online is true)
execute function private.guard_suspended_player();

create function private.guard_suspended_online_action()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_user_id uuid;
begin
  case tg_table_name
    when 'messages' then
      select p.user_id into v_user_id
      from public.players p
      join public.rooms r on r.id = p.room_id
      where p.id = new.player_id and p.room_id = new.room_id and r.game_mode = 'online';
    when 'cups' then
      v_user_id := new.created_by;
    when 'friend_room_invites' then
      v_user_id := new.inviter_id;
    when 'friendships' then
      v_user_id := new.requested_by;
  end case;

  perform private.assert_not_suspended(v_user_id);
  return new;
end;
$function$;

create trigger guard_suspended_chat before insert on public.messages
for each row execute function private.guard_suspended_online_action();
create trigger guard_suspended_cup before insert on public.cups
for each row execute function private.guard_suspended_online_action();
create trigger guard_suspended_friend_invite before insert on public.friend_room_invites
for each row execute function private.guard_suspended_online_action();
create trigger guard_suspended_friend_request before insert on public.friendships
for each row when (new.status = 'pending')
execute function private.guard_suspended_online_action();

create function private.room_moderation_target(p_caller uuid, p_player_id uuid)
returns table (user_id uuid, room_id uuid, username text)
language sql
stable
set search_path = ''
as $function$
  select p.user_id, p.room_id, p.username
  from public.players p
  join auth.users u on u.id = p.user_id
  join public.rooms r on r.id = p.room_id
  where p.id = p_player_id and p.user_id <> p_caller and r.game_mode = 'online'
    and exists (
      select 1 from public.players caller
      where caller.room_id = p.room_id and caller.user_id = p_caller
    );
$function$;

create function private.write_player_report(
  p_caller uuid, p_player_id uuid, p_category text, p_message_id uuid, p_legacy_reason text
) returns uuid
language plpgsql
set search_path = ''
as $function$
declare
  v_target record;
  v_message_text text;
  v_report_id uuid;
  v_now timestamptz;
begin
  select * into v_target from private.room_moderation_target(p_caller, p_player_id);
  if not found then
    raise exception using errcode = '42501', message = 'REPORT_TARGET_UNAVAILABLE';
  end if;

  if p_message_id is not null then
    select m.content into v_message_text
    from public.messages m
    where m.id = p_message_id and m.room_id = v_target.room_id
      and m.player_id = p_player_id and m.round_id is not null
      and private.can_view_chat_message(m.room_id, m.player_id);

    if not found then
      raise exception using errcode = '42501', message = 'REPORT_TARGET_UNAVAILABLE';
    end if;
  end if;

  -- A separate two-key namespace keeps report quotas independent of room locks.
  perform pg_catalog.pg_advisory_xact_lock(6007, pg_catalog.hashtext(p_caller::text));

  if p_message_id is null then
    select r.id into v_report_id from private.player_reports r
    where r.reporter_id = p_caller and r.reported_id = v_target.user_id
      and r.room_id = v_target.room_id and r.message_id is null;
  else
    select r.id into v_report_id from private.player_reports r
    where r.reporter_id = p_caller and r.message_id = p_message_id;
  end if;
  if v_report_id is not null then
    return v_report_id;
  end if;

  v_now := clock_timestamp();
  if (
    select count(*) from private.player_reports r
    where r.reporter_id = p_caller and r.created_at > v_now - interval '1 hour'
  ) >= 5 then
    raise exception using errcode = 'P0001', message = 'REPORT_RATE_LIMITED';
  end if;

  begin
    insert into private.player_reports (
      reporter_id, reported_id, room_id, message_id, reported_name, message_text,
      legacy_reason, category, created_at
    )
    values (
      p_caller, v_target.user_id, v_target.room_id, p_message_id, v_target.username,
      v_message_text, p_legacy_reason, p_category, v_now
    )
    returning id into v_report_id;
  exception when foreign_key_violation then
    raise exception using errcode = '42501', message = 'REPORT_TARGET_UNAVAILABLE';
  end;

  delete from private.player_reports r
  where r.id in (
    select old.id from private.player_reports old
    where old.created_at < v_now - interval '90 days'
    order by old.created_at, old.id
    limit 200
    for update skip locked
  );

  return v_report_id;
end;
$function$;

create function public.report_player(p_player_id uuid, p_category text, p_message_id uuid default null)
returns uuid
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;
  if p_category is null or p_category not in ('abuse', 'harassment', 'name', 'spam', 'other') then
    raise exception using errcode = '22023', message = 'INVALID_REPORT_CATEGORY';
  end if;

  return private.write_player_report(v_uid, p_player_id, p_category, p_message_id, null);
end;
$function$;

create function public.block_room_player(p_player_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_uid uuid := auth.uid();
  v_target uuid;
begin
  if v_uid is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  select p.user_id into v_target from private.room_moderation_target(v_uid, p_player_id) p;
  if not found then
    raise exception using errcode = '42501', message = 'REPORT_TARGET_UNAVAILABLE';
  end if;
  perform public.block_user(v_target);
exception when no_data_found or foreign_key_violation then
  raise exception using errcode = '42501', message = 'REPORT_TARGET_UNAVAILABLE';
end;
$function$;

create or replace function private.can_view_chat_message(
  p_room_id uuid,
  p_sender_player_id uuid
) returns boolean
language sql
stable
security definer
set search_path = ''
as $function$
  select exists (
    select 1
    from public.players caller
    where caller.room_id = p_room_id
      and caller.user_id = (select auth.uid())
      and not exists (
        select 1
        from public.player_mutes pm
        where pm.room_id = p_room_id
          and pm.muter_player_id = caller.id
          and pm.muted_player_id = p_sender_player_id
      )
      and not exists (
        select 1
        from public.players sender
        join public.user_blocks b on b.blocked_id = sender.user_id
        where sender.id = p_sender_player_id and b.blocker_id = caller.user_id
      )
  );
$function$;

create or replace function public.list_chat_messages(
  p_room_id uuid,
  p_round_id uuid,
  p_before_created_at timestamp with time zone default null,
  p_before_id uuid default null,
  p_limit integer default 30
) returns table (
  id uuid,
  room_id uuid,
  round_id uuid,
  player_id uuid,
  username text,
  content text,
  created_at timestamp with time zone,
  asked_player_id uuid,
  reply_to_id uuid
)
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_uid uuid := auth.uid();
  v_player_id uuid;
  v_limit integer := least(greatest(coalesce(p_limit, 30), 1), 50);
begin
  if v_uid is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  if (p_before_created_at is null) <> (p_before_id is null) then
    raise exception using errcode = '22023', message = 'INVALID_CHAT_CURSOR';
  end if;

  select p.id into v_player_id
  from public.players p
  where p.room_id = p_room_id
    and p.user_id = v_uid;

  if v_player_id is null then
    raise exception using errcode = '42501', message = 'ROOM_PARTICIPANT_REQUIRED';
  end if;

  if not exists (
    select 1
    from public.rounds r
    where r.id = p_round_id
      and r.room_id = p_room_id
  ) then
    raise exception using errcode = 'P0002', message = 'ROUND_NOT_FOUND';
  end if;

  return query
  select m.id, m.room_id, m.round_id, m.player_id, p.username, m.content, m.created_at,
         m.asked_player_id, m.reply_to_id
  from public.messages m
  join public.players p on p.id = m.player_id
  where m.room_id = p_room_id
    and m.round_id = p_round_id
    and (
      p_before_created_at is null
      or (m.created_at, m.id) < (p_before_created_at, p_before_id)
    )
    and not exists (
      select 1
      from public.player_mutes pm
      where pm.room_id = p_room_id
        and pm.muter_player_id = v_player_id
        and pm.muted_player_id = m.player_id
    )
    and not exists (
      select 1 from public.user_blocks b
      where b.blocker_id = v_uid and b.blocked_id = p.user_id
    )
  order by m.created_at desc, m.id desc
  limit v_limit;
end;
$function$;

create or replace function public.report_chat_message(
  p_message_id uuid,
  p_reason text
) returns uuid
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_uid uuid := auth.uid();
  v_reason text := btrim(coalesce(p_reason, ''));
  v_player_id uuid;
begin
  if v_uid is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  if char_length(v_reason) < 1 or char_length(v_reason) > 500 then
    raise exception using errcode = '22023', message = 'INVALID_REPORT_REASON';
  end if;

  select m.player_id into v_player_id
  from public.messages m
  where m.id = p_message_id;

  return private.write_player_report(v_uid, v_player_id, 'other', p_message_id, v_reason);
exception when insufficient_privilege then
  raise exception using errcode = '42501', message = 'ROOM_PARTICIPANT_REQUIRED';
end;
$function$;

create or replace function private.join_room_core(
  p_room_code text,
  p_username text,
  p_avatar_id text
) returns jsonb
    language plpgsql security definer
    set search_path to ''
    as $$
declare
  v_user_id uuid := (select auth.uid());
  v_username text := btrim(p_username);
  v_avatar_id text :=
    case when p_avatar_id ~ '^a[0-9]{2}$' then p_avatar_id else null end;
  v_room public.rooms%rowtype;
  v_player public.players%rowtype;
  v_online_count integer;
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  if char_length(v_username) < 2 or char_length(v_username) > 20 then
    raise exception using errcode = '22023', message = 'INVALID_USERNAME';
  end if;

  select r.* into v_room
  from public.rooms r
  where r.room_code = btrim(p_room_code)
    and r.game_mode = 'online';

  if not found then
    raise exception using errcode = 'P0002', message = 'ROOM_NOT_FOUND';
  end if;

  perform private.lock_room(v_room.id);

  select r.* into v_room
  from public.rooms r
  where r.id = v_room.id;

  if v_room.status <> 'waiting' then
    raise exception using errcode = 'P0001', message = 'ROOM_ALREADY_STARTED';
  end if;

  perform private.assert_not_suspended(v_user_id);

  select p.* into v_player
  from public.players p
  where p.room_id = v_room.id
    and p.user_id = v_user_id;

  if exists (
    select 1
    from public.players p
    where p.room_id = v_room.id
      and lower(p.username) = lower(v_username)
      and (v_player.id is null or p.id <> v_player.id)
  ) then
    raise exception using errcode = '23505', message = 'USERNAME_TAKEN';
  end if;

  select count(*) into v_online_count
  from public.players p
  where p.room_id = v_room.id
    and p.is_online is true
    and (v_player.id is null or p.id <> v_player.id);

  if v_online_count >= v_room.max_players then
    raise exception using errcode = 'P0001', message = 'ROOM_FULL';
  end if;

  if v_player.id is null then
    insert into public.players(
      room_id,
      user_id,
      username,
      score,
      is_host,
      is_online,
      last_seen_at,
      avatar_id
    )
    values (
      v_room.id,
      v_user_id,
      v_username,
      0,
      false,
      true,
      now(),
      v_avatar_id
    )
    returning * into v_player;
  else
    update public.players p
    set username = v_username,
        is_online = true,
        last_seen_at = now(),
        avatar_id = coalesce(v_avatar_id, p.avatar_id)
    where p.id = v_player.id
    returning * into v_player;
  end if;

  return jsonb_build_object(
    'room', to_jsonb(v_room),
    'player', to_jsonb(v_player)
  );
end;
$$;

create or replace function private.request_friend(p_me uuid, p_target uuid)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_low uuid := least(p_me, p_target);
  v_high uuid := greatest(p_me, p_target);
  v_row public.friendships%rowtype;
begin
  if p_me = p_target then
    raise exception using errcode = '22023', message = 'CANNOT_ADD_SELF';
  end if;

  perform private.ensure_friend_code(p_me);
  perform private.ensure_friend_code(p_target);

  perform private.lock_friend_accounts(p_me, p_target);
  perform private.assert_not_suspended(p_me);

  if exists (
    select 1 from public.user_blocks b
    where b.blocker_id = p_me and b.blocked_id = p_target
  ) then
    raise exception using errcode = 'P0001', message = 'UNBLOCK_FIRST';
  end if;

  select f.* into v_row
  from public.friendships f
  where f.user_low = v_low and f.user_high = v_high
  for update;

  if found then
    if v_row.status = 'accepted' then
      return jsonb_build_object('status', 'accepted');
    end if;

    if v_row.requested_by = p_me then
      return jsonb_build_object('status', 'sent');
    end if;

    -- They asked me first: this accepts their request. Both people's friend
    -- counts are checked.
    if (
      select count(*) from public.friendships f
      where (f.user_low = p_me or f.user_high = p_me) and f.status = 'accepted'
    ) >= 200 or (
      select count(*) from public.friendships f
      where (f.user_low = p_target or f.user_high = p_target) and f.status = 'accepted'
    ) >= 200 then
      raise exception using errcode = 'P0001', message = 'FRIEND_LIMIT_REACHED';
    end if;

    update public.friendships f
    set status = 'accepted', responded_at = now()
    where f.user_low = v_low and f.user_high = v_high;

    return jsonb_build_object('status', 'accepted');
  end if;

  if (
    select count(*) from public.friendships f
    where (f.user_low = p_me or f.user_high = p_me) and f.status = 'accepted'
  ) >= 200 or (
    select count(*) from public.friendships f
    where f.requested_by = p_me and f.status = 'pending'
  ) >= 50 then
    raise exception using errcode = 'P0001', message = 'FRIEND_LIMIT_REACHED';
  end if;

  if exists (
    select 1 from public.user_blocks b
    where b.blocker_id = p_target and b.blocked_id = p_me
  ) then
    return jsonb_build_object('status', 'sent');
  end if;

  insert into public.friendships (user_low, user_high, requested_by, status)
  values (v_low, v_high, p_me, 'pending');

  return jsonb_build_object('status', 'sent');
end;
$$;

create or replace function public.create_rematch(
  p_previous_room_id uuid,
  p_request_id uuid,
  p_category text,
  p_max_rounds integer,
  p_max_players integer,
  p_round_duration integer,
  p_host_username text,
  p_local_names text[] default array[]::text[],
  p_avatar_id text default null,
  p_local_avatar_ids text[] default null
)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_user_id uuid := (select auth.uid());
  v_previous public.rooms%rowtype;
  v_result jsonb;
  v_room_id uuid;
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  select r.* into v_previous
  from public.rooms r
  where r.id = p_previous_room_id;

  if not found then
    raise exception using errcode = 'P0002', message = 'ROOM_NOT_FOUND';
  end if;

  if v_previous.status <> 'finished' then
    raise exception using errcode = 'P0001', message = 'ROOM_NOT_FINISHED';
  end if;

  -- The host may have been marked offline by stale cleanup while sitting on
  -- the Game Over screen, so host status, not presence, is what counts here.
  if not exists (
    select 1
    from public.players p
    where p.room_id = p_previous_room_id
      and p.user_id = v_user_id
      and p.is_host is true
  ) then
    raise exception using errcode = '42501', message = 'HOST_REQUIRED';
  end if;

  if v_previous.game_mode = 'online' then
    perform private.assert_not_suspended(v_user_id);
  end if;

  -- Same validation, idempotency (p_request_id) and player rows as a normal room.
  v_result := public.create_room(
    p_request_id,
    p_category,
    p_max_rounds,
    p_max_players,
    p_round_duration,
    v_previous.game_mode,
    p_host_username,
    case when v_previous.game_mode = 'local'
      then coalesce(p_local_names, array[]::text[])
      else array[]::text[]
    end,
    p_avatar_id,
    case when v_previous.game_mode = 'local'
      then p_local_avatar_ids
      else null
    end
  );
  v_room_id := (v_result -> 'room' ->> 'id')::uuid;

  update public.rooms r
  set rematch_of = p_previous_room_id
  where r.id = v_room_id
    and r.rematch_of is null;

  if v_previous.game_mode = 'online' then
    with sent as (
    insert into public.room_invites (room_id, previous_room_id, user_id, username)
    select distinct on (p.user_id) v_room_id, p_previous_room_id, p.user_id,
           case when private.has_blocked_text(p.username) then 'Player' else p.username end
    from public.players p
    where p.room_id = p_previous_room_id
      and p.user_id <> v_user_id
      -- A block in either direction means no invite.
      and not exists (
        select 1
        from public.user_blocks b
        where (b.blocker_id = v_user_id and b.blocked_id = p.user_id)
           or (b.blocker_id = p.user_id and b.blocked_id = v_user_id)
      )
    order by p.user_id, p.created_at desc
    on conflict (room_id, user_id) do nothing
      returning room_id, user_id
    )
    insert into private.rematch_invite_origins (room_id, user_id, inviter_id)
    select s.room_id, s.user_id, v_user_id from sent s;
  end if;

  return v_result;
end;
$function$;

create or replace function public.respond_rematch_invite(
  p_room_id uuid,
  p_accept boolean
)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_user_id uuid := (select auth.uid());
  v_invite public.room_invites%rowtype;
  v_room_code text;
  v_avatar_id text;
  v_previous_name text;
  v_name text;
  v_result jsonb;
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  select i.* into v_invite
  from public.room_invites i
  where i.room_id = p_room_id
    and i.user_id = v_user_id
  for update;

  if not found then
    raise exception using errcode = 'P0002', message = 'INVITE_NOT_FOUND';
  end if;

  if not coalesce(p_accept, false) then
    update public.room_invites i
    set status = 'declined', responded_at = now()
    where i.room_id = p_room_id and i.user_id = v_user_id;
    return null;
  end if;

  if v_invite.status <> 'accepted' and exists (
    select 1
    from private.rematch_invite_origins o
    join public.user_blocks b
      on (b.blocker_id = o.inviter_id and b.blocked_id = v_user_id)
      or (b.blocker_id = v_user_id and b.blocked_id = o.inviter_id)
    where o.room_id = p_room_id and o.user_id = v_user_id
  ) then
    raise exception using errcode = 'P0002', message = 'INVITE_NOT_FOUND';
  end if;

  select r.room_code into v_room_code
  from public.rooms r
  where r.id = p_room_id;

  select p.avatar_id, p.username into v_avatar_id, v_previous_name
  from public.players p
  where p.room_id = v_invite.previous_room_id
    and p.user_id = v_user_id
  order by p.created_at desc
  limit 1;

  v_name := v_invite.username;
  if private.has_blocked_text(v_name)
     or (v_name = 'Player' and private.has_blocked_text(v_previous_name)) then
    perform private.lock_room(p_room_id);
    select p.username into v_name
    from public.players p
    where p.room_id = p_room_id and p.user_id = v_user_id
      and not private.has_blocked_text(p.username);

    v_name := coalesce(v_name, private.available_room_name(p_room_id, 'Player'));
  end if;

  -- The join core checks waiting status, capacity and unique usernames.
  v_result := private.join_room_core(v_room_code, v_name, v_avatar_id);

  update public.room_invites i
  set status = 'accepted', responded_at = now()
  where i.room_id = p_room_id and i.user_id = v_user_id;

  return v_result;
end;
$function$;

revoke all on table private.player_reports, private.account_suspensions,
  private.rematch_invite_origins, private.open_player_reports from public, anon, authenticated, service_role;

revoke all on function private.suspend_account(uuid, timestamptz, text),
  private.lift_suspension(uuid), private.close_report(uuid, text), private.purge_moderation_data(),
  private.assert_not_suspended(uuid), private.guard_suspended_player(),
  private.guard_suspended_online_action(), private.room_moderation_target(uuid, uuid),
  private.write_player_report(uuid, uuid, text, uuid, text)
from public, anon, authenticated, service_role;

revoke all on function public.report_player(uuid, text, uuid), public.report_chat_message(uuid, text),
  public.block_room_player(uuid), public.list_chat_messages(uuid, uuid, timestamptz, uuid, integer),
  public.create_rematch(uuid, uuid, text, integer, integer, integer, text, text[], text, text[]),
  public.respond_rematch_invite(uuid, boolean) from public, anon, authenticated, service_role;
grant execute on function public.report_player(uuid, text, uuid), public.report_chat_message(uuid, text),
  public.block_room_player(uuid), public.list_chat_messages(uuid, uuid, timestamptz, uuid, integer),
  public.create_rematch(uuid, uuid, text, integer, integer, integer, text, text[], text, text[]),
  public.respond_rematch_invite(uuid, boolean) to authenticated, postgres;

notify pgrst, 'reload schema';
