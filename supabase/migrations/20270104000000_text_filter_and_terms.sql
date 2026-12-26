create table if not exists private.blocked_terms (
  term text collate pg_catalog."C" primary key
);

alter table private.blocked_terms enable row level security;
revoke all on table private.blocked_terms from public, anon, authenticated, service_role;

insert into private.blocked_terms (term) values
  ('fuck'), ('fucker'), ('fucking'), ('motherfucker'), ('shit'), ('asshole'),
  ('cunt'), ('nigger'), ('raghead'), ('wetback'), ('send nudes'),
  ('bitch'), ('bitches'), ('whore'), ('slut'), ('sluts'), ('pussy'), ('faggot'),
  ('faggots'), ('nigga'), ('niggers'), ('dickhead'), ('cocksucker'), ('blowjob'),
  ('wanker'),
  ('كسمك'), ('كسم'), ('شرموطة'), ('متناك'), ('متناكة'), ('منيوك'), ('منيوكة'),
  ('قحبة'), ('كس امك'), ('كس اختك'), ('ابن القحبة'),
  ('شرموط'), ('شرموطه'), ('شراميط'), ('قحبه'), ('قحاب'), ('متناكه'), ('متناكين'),
  ('منيوكه'), ('خولات'), ('عرص'), ('معرص'), ('زبي'), ('طيز'), ('طيزك'), ('انيكك'),
  ('هنيكك'), ('بنيكك'), ('اتناك'), ('ينيكك'), ('نيكك'), ('مخنث'), ('ديوث'),
  ('كسمين امك'), ('كس امكم'), ('كس ام'), ('كسختك'),
  ('kosomak'), ('kosomk'), ('kosomen'), ('sharmoota'), ('sharmouta'), ('sharmota'),
  ('khawal'), ('5awal'), ('metnak'), ('mtnak'), ('m3ars')
on conflict (term) do nothing;

create or replace function private.normalize_filter_text(p_text text)
returns text
language sql
stable
set search_path = ''
as $$
  select regexp_replace(
    translate(
      regexp_replace(
        normalize(lower(left(coalesce(p_text, ''), 500) collate pg_catalog."und-x-icu"), NFD),
        U&'[\00ad\0300-\036f\0610-\061a\061c\0640\064b-\065f\0670\06d6-\06dc\06df-\06e4\06e7\06e8\06ea-\06ed\0898-\089f\08ca-\08e1\08e3-\08ff\180e\1ab0-\1aff\1dc0-\1dff\200b-\200f\202a-\202e\2060-\206f\20d0-\20ff\fe00-\fe0f\fe20-\fe2f\feff]',
        '', 'g'
      ),
      'آأإٱىی', 'اااايي'
    ) collate pg_catalog."und-x-icu",
    '([[:alpha:]])\1{2,}', '\1', 'g'
  );
$$;

create or replace function private.has_blocked_text(p_text text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  with tokens as (
    select t.parts[1] as token, t.pos,
           lead(t.parts[1]) over (order by t.pos) as next_token
    from regexp_matches(
      private.normalize_filter_text(p_text) collate pg_catalog."und-x-icu",
      '[[:alnum:]]+', 'g'
    ) with ordinality as t(parts, pos)
  ), single_letters as (
    select token, pos, pos - row_number() over (order by pos) as run
    from tokens
    where token collate pg_catalog."und-x-icu" ~ '^[[:alpha:]]$'
  ), candidates as (
    select token from tokens
    union all
    select token || ' ' || next_token from tokens where next_token is not null
    union all
    -- Join whole runs of spaced letters so embedded fragments stay unmatched.
    select private.normalize_filter_text(string_agg(token, '' order by pos))
    from single_letters
    group by run
    having count(*) > 1
  )
  select exists (
    select 1
    from private.blocked_terms b
    where b.term collate pg_catalog."C" = any (array(
      select c.token from candidates c
      union all
      select substr(c.token, n + 1)
      from candidates c
      cross join generate_series(1, 4) as g(n)
      where left(c.token, n) ~ '^[وف]?([بك]?ال|لل|[بكل])?$'
        and substr(c.token, n + 1, 1) ~ '^[ء-ي]$' collate pg_catalog."C"
    ))
  );
$$;

revoke all on function private.normalize_filter_text(text), private.has_blocked_text(text)
  from public, anon, authenticated, service_role;
grant execute on function private.has_blocked_text(text) to service_role;

create or replace function private.validate_hint_content()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' then
    if new.content is not distinct from old.content then
      return new;
    end if;
  end if;

  -- Leave length and null errors to the existing table constraints.
  if new.content is null or char_length(new.content) not between 2 and 200 then
    return new;
  end if;

  if private.has_blocked_text(new.content) then
    raise exception using errcode = '22023', message = 'CONTENT_NOT_ALLOWED';
  end if;

  return new;
end;
$$;

revoke all on function private.validate_hint_content() from public, anon, authenticated, service_role;
drop trigger if exists trigger_filter_hint_content on public.hints;
create trigger trigger_filter_hint_content
before insert or update of content on public.hints
for each row execute function private.validate_hint_content();

create or replace function private.validate_player_username()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' then
    if new.username is not distinct from old.username then
      return new;
    end if;
  end if;

  if not private.is_safe_display_name(new.username)
     or private.has_blocked_text(new.username) then
    raise exception using errcode = '22023', message = 'INVALID_USERNAME';
  end if;

  return new;
end;
$$;

create or replace function private.validate_cup_name()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' then
    if new.name is not distinct from old.name then
      return new;
    end if;
  end if;

  if not private.is_safe_display_name(new.name)
     or private.has_blocked_text(new.name) then
    raise exception using errcode = 'P0001', message = 'INVALID_CUP_NAME';
  end if;

  return new;
end;
$$;

create or replace function public.send_chat_message(
  p_room_id uuid,
  p_round_id uuid,
  p_content text,
  p_asked_player_id uuid default null,
  p_reply_to_id uuid default null
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_uid uuid := auth.uid();
  v_content text := btrim(coalesce(p_content, ''));
  v_player_id uuid;
  v_username text;
  v_message_id uuid;
  v_created_at timestamp with time zone;
  v_phase text;
begin
  if v_uid is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  if char_length(v_content) < 1 or char_length(v_content) > 500
     or not private.has_visible_text(v_content) then
    raise exception using errcode = '22023', message = 'INVALID_CHAT_CONTENT';
  end if;

  if private.has_blocked_text(v_content) then
    raise exception using errcode = '22023', message = 'CONTENT_NOT_ALLOWED';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(v_uid::text, 0)
  );

  select p.id, p.username
    into v_player_id, v_username
  from public.players p
  where p.room_id = p_room_id
    and p.user_id = v_uid
    and p.is_online = true;

  if v_player_id is null then
    raise exception using errcode = '42501', message = 'ROOM_PARTICIPANT_REQUIRED';
  end if;

  if not exists (
    select 1
    from public.rounds r
    join public.round_participants rp on rp.round_id = r.id
    where r.id = p_round_id
      and r.room_id = p_room_id
      and rp.player_id = v_player_id
  ) then
    raise exception using errcode = '42501', message = 'ROUND_PARTICIPANT_REQUIRED';
  end if;

  -- A resend (retry, double tap) is the message already sent. The sender's
  -- advisory lock above serialises this check, and it comes before the rate
  -- limits so a resend never counts against them.
  select m.id, m.created_at
    into v_message_id, v_created_at
  from public.messages m
  where m.player_id = v_player_id
    and m.round_id = p_round_id
    and m.content = v_content
    and m.asked_player_id is not distinct from p_asked_player_id
    and m.reply_to_id is not distinct from p_reply_to_id
    and m.created_at >= now() - interval '3 seconds'
  order by m.created_at desc, m.id desc
  limit 1;

  if v_message_id is null then
    if (
      select count(*)
      from public.messages m
      where m.player_id = v_player_id
        and m.created_at >= now() - interval '10 seconds'
    ) >= 5 then
      raise exception using errcode = 'P0001', message = 'CHAT_RATE_LIMITED';
    end if;

    if p_asked_player_id is not null or p_reply_to_id is not null then
      if p_asked_player_id is not null and p_reply_to_id is not null then
        raise exception using errcode = '42501', message = 'INVALID_CHAT_TARGET';
      end if;

      -- Only the phase is read from the round.
      select r.phase
        into v_phase
      from public.rounds r
      where r.id = p_round_id;

      if v_phase is distinct from 'hints' then
        raise exception using errcode = '42501', message = 'INVALID_CHAT_TARGET';
      end if;

      if p_asked_player_id is not null then
        if p_asked_player_id = v_player_id
           or not exists (
             select 1
             from public.round_participants rp
             where rp.round_id = p_round_id
               and rp.player_id = p_asked_player_id
           ) then
          raise exception using errcode = '42501', message = 'INVALID_CHAT_TARGET';
        end if;

        -- The sender's advisory lock above serialises this check.
        if exists (
          select 1
          from public.messages m
          where m.asked_player_id = p_asked_player_id
            and m.player_id = v_player_id
            and m.created_at >= now() - interval '10 seconds'
        ) then
          raise exception using errcode = 'P0001', message = 'CHAT_RATE_LIMITED';
        end if;
      elsif not exists (
        select 1
        from public.messages m
        where m.id = p_reply_to_id
          and m.room_id = p_room_id
          and m.round_id = p_round_id
          and m.asked_player_id = v_player_id
      ) then
        raise exception using errcode = '42501', message = 'INVALID_CHAT_TARGET';
      end if;
    end if;

    insert into public.messages (room_id, round_id, player_id, content, asked_player_id, reply_to_id)
    values (p_room_id, p_round_id, v_player_id, v_content, p_asked_player_id, p_reply_to_id)
    returning id, created_at into v_message_id, v_created_at;
  end if;

  return jsonb_build_object(
    'id', v_message_id,
    'room_id', p_room_id,
    'round_id', p_round_id,
    'player_id', v_player_id,
    'username', v_username,
    'content', v_content,
    'created_at', v_created_at,
    'asked_player_id', p_asked_player_id,
    'reply_to_id', p_reply_to_id
  );
end;
$function$;

create or replace function private.friend_person(p_user_id uuid, p_meta jsonb)
returns jsonb
language sql
stable
set search_path to ''
as $$
  select jsonb_build_object(
    'user_id', p_user_id,
    'display_name', coalesce(
      (
        select case when private.has_blocked_text(c.name) then 'Player' else c.name end
        from (
          select 1 as ord,
                 case when jsonb_typeof(p_meta) = 'object'
                       and jsonb_typeof(p_meta -> 'display_name') = 'string'
                      then btrim(p_meta ->> 'display_name') end as name
          union all
          select 2,
                 case when jsonb_typeof(p_meta) = 'object'
                       and jsonb_typeof(p_meta -> 'username') = 'string'
                      then btrim(p_meta ->> 'username') end
        ) c
        where char_length(c.name) between 2 and 20
        order by c.ord
        limit 1
      ),
      'Player'
    ),
    'avatar_id',
      case when jsonb_typeof(p_meta) = 'object'
            and jsonb_typeof(p_meta -> 'avatar_id') = 'string'
            and (p_meta ->> 'avatar_id') ~ '^a[0-9]{2}$'
           then p_meta ->> 'avatar_id' end
  );
$$;

-- The caller holds the room lock used by the join core.
create or replace function private.available_room_name(p_room_id uuid, p_base text)
returns text
language sql
stable
set search_path = ''
as $$
  select c.name
  from (
    select g.n,
           case when g.n = 1 then p_base
                else rtrim(left(p_base, 20 - char_length(' ' || g.n::text))) || ' ' || g.n::text
           end as name
    from generate_series(
      1,
      (select count(*)::integer + 1 from public.players p where p.room_id = p_room_id)
    ) as g(n)
  ) c
  where not exists (
    select 1 from public.players p
    where p.room_id = p_room_id and lower(p.username) = lower(c.name)
  )
    and not private.has_blocked_text(c.name)
  order by c.n
  limit 1;
$$;

revoke all on function private.available_room_name(uuid, text)
  from public, anon, authenticated, service_role;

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
    on conflict (room_id, user_id) do nothing;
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

create or replace function public.respond_friend_room_invite(p_invite_id uuid, p_accept boolean)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_me uuid := (select auth.uid());
  v_peek public.friend_room_invites%rowtype;
  v_invite public.friend_room_invites%rowtype;
  v_room public.rooms%rowtype;
  v_existing public.players%rowtype;
  v_person jsonb;
  v_base text;
  v_name text;
  v_avatar_id text;
  v_result jsonb;
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  -- Unlocked read, only to learn the room.
  select i.* into v_peek
  from public.friend_room_invites i
  where i.id = p_invite_id
    and i.invitee_id = v_me;

  if not found then
    raise exception using errcode = 'P0002', message = 'INVITE_NOT_FOUND';
  end if;

  if not coalesce(p_accept, false) then
    -- Only the invite row is written, so no room or account lock is needed
    -- (the invite row is last in the lock order). Expired invites decline
    -- fine; answered or cancelled ones are left alone.
    update public.friend_room_invites i
    set status = 'declined', responded_at = now()
    where i.id = p_invite_id
      and i.invitee_id = v_me
      and i.status = 'pending';
    return null;
  end if;

  -- 1. room
  perform private.lock_room(v_peek.room_id);

  select r.* into v_room
  from public.rooms r
  where r.id = v_peek.room_id;

  if not found then
    raise exception using errcode = 'P0002', message = 'INVITE_NOT_FOUND';
  end if;

  -- 2. accounts
  perform private.lock_friend_accounts(v_me, v_peek.inviter_id);

  -- 3. invite row, then check everything again
  select i.* into v_invite
  from public.friend_room_invites i
  where i.id = p_invite_id
    and i.invitee_id = v_me
  for update;

  if not found then
    raise exception using errcode = 'P0002', message = 'INVITE_NOT_FOUND';
  end if;

  select p.* into v_existing
  from public.players p
  where p.room_id = v_room.id
    and p.user_id = v_me;

  -- Accepting twice: same result while I am still in the waiting room.
  if v_invite.status = 'accepted' then
    if v_room.status = 'waiting' and v_existing.id is not null then
      return jsonb_build_object('room_id', v_room.id, 'username', v_existing.username);
    end if;
    if v_room.status <> 'waiting' then
      raise exception using errcode = 'P0001', message = 'INVITE_EXPIRED';
    end if;
    raise exception using errcode = 'P0002', message = 'INVITE_NOT_FOUND';
  end if;

  if v_invite.status <> 'pending' then
    raise exception using errcode = 'P0002', message = 'INVITE_NOT_FOUND';
  end if;

  if v_invite.created_at <= now() - interval '30 minutes'
     or v_room.status is distinct from 'waiting'
     or v_room.game_mode is distinct from 'online' then
    raise exception using errcode = 'P0001', message = 'INVITE_EXPIRED';
  end if;

  if not exists (
    select 1 from public.friendships f
    where f.user_low = least(v_me, v_invite.inviter_id)
      and f.user_high = greatest(v_me, v_invite.inviter_id)
      and f.status = 'accepted'
  ) or exists (
    select 1 from public.user_blocks b
    where (b.blocker_id = v_me and b.blocked_id = v_invite.inviter_id)
       or (b.blocker_id = v_invite.inviter_id and b.blocked_id = v_me)
  ) then
    raise exception using errcode = '42501', message = 'NOT_FRIENDS';
  end if;

  if v_existing.id is not null then
    -- Keep my name, seat and seat avatar in this room.
    v_name := v_existing.username;
    v_avatar_id := v_existing.avatar_id;
  else
    select private.friend_person(u.id, u.raw_user_meta_data) into v_person
    from auth.users u
    where u.id = v_me;

    v_base := coalesce(v_person ->> 'display_name', 'Player');
    v_avatar_id := v_person ->> 'avatar_id';

    v_name := coalesce(
      private.available_room_name(v_room.id, v_base),
      private.available_room_name(v_room.id, 'Player')
    );
  end if;

  -- Capacity, status and username rules stay in the join core. It re-enters
  -- the room lock this call already holds.
  v_result := private.join_room_core(v_room.room_code, v_name, v_avatar_id);

  update public.friend_room_invites i
  set status = 'accepted', responded_at = now()
  where i.id = v_invite.id;

  return jsonb_build_object(
    'room_id', v_room.id,
    'username', v_result -> 'player' ->> 'username'
  );
end;
$$;

create or replace function public.create_cup(p_name text)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $$
declare
  v_me uuid := (select auth.uid());
  -- Trim spaces and reject control characters anywhere, including the ends.
  v_name text := pg_catalog.btrim(p_name);
  v_now timestamptz;
  v_id uuid;
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;
  if v_name is null or pg_catalog.char_length(v_name) not between 2 and 24
     or v_name ~ '[[:cntrl:]]' or private.has_blocked_text(v_name) then
    raise exception using errcode = 'P0001', message = 'INVALID_CUP_NAME';
  end if;

  perform private.lock_cup_account(v_me);
  v_now := pg_catalog.clock_timestamp();

  -- The account lock above serialises this check.
  select c.id into v_id
  from public.cups c
  where c.created_by = v_me
    and c.name = v_name
    and c.created_at >= v_now - interval '10 seconds'
    and exists (
      select 1 from public.cup_members m
      where m.cup_id = c.id and m.user_id = v_me and m.left_at is null
    )
  order by c.created_at desc, c.id
  limit 1;
  if v_id is not null then
    return pg_catalog.jsonb_build_object('id', v_id);
  end if;

  if (
    select pg_catalog.count(*) from public.cup_members m
    join public.cups c on c.id = m.cup_id
    where m.user_id = v_me and m.left_at is null and c.ends_at > v_now
  ) >= 5 then
    raise exception using errcode = 'P0001', message = 'CUP_LIMIT_REACHED';
  end if;

  loop
    insert into public.cups (name, code, created_by, created_at, ends_at)
    values (v_name, private.random_friend_code(), v_me, v_now, v_now + interval '336 hours')
    on conflict (code) do nothing
    returning id into v_id;
    exit when found;
  end loop;

  insert into public.cup_members (cup_id, user_id, joined_at) values (v_id, v_me, v_now);
  return pg_catalog.jsonb_build_object('id', v_id);
end;
$$;

create table if not exists private.terms_acceptances (
  user_id uuid not null references auth.users(id) on delete cascade,
  version integer not null,
  accepted_at timestamptz not null default now(),
  primary key (user_id, version)
);

alter table private.terms_acceptances enable row level security;
revoke all on table private.terms_acceptances from public, anon, authenticated, service_role;

-- Record acceptance without gating gameplay writes so older app builds still work.
create or replace function public.accept_terms(p_version integer)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  if p_version is distinct from 1 then
    raise exception using errcode = '22023', message = 'INVALID_TERMS_VERSION';
  end if;

  insert into private.terms_acceptances (user_id, version)
  values (v_user_id, p_version)
  on conflict (user_id, version) do nothing;
end;
$$;

create or replace function public.get_my_terms_version()
returns integer
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  return coalesce((
    select max(t.version) from private.terms_acceptances t where t.user_id = v_user_id
  ), 0);
end;
$$;

revoke all on function public.accept_terms(integer), public.get_my_terms_version()
  from public, anon, authenticated, service_role;
grant execute on function public.accept_terms(integer), public.get_my_terms_version()
  to authenticated;

notify pgrst, 'reload schema';
