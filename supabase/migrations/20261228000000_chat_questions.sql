-- 012 Chat questions.
--
-- A chat message can now ask one player of the round a question
-- (asked_player_id) or answer a question that was asked to the sender
-- (reply_to_id), never both. Both columns are nullable and use ON DELETE SET
-- NULL; the check only forbids both being set, and SET NULL can only clear a
-- column, so a delete can never violate it.
--
-- public.send_chat_message gains two optional parameters. With both null it
-- behaves exactly as before, and the old named 3-argument call still resolves.
-- Asking and replying are only allowed during 'hints' and follow the same
-- rules for every player in the round, whatever their secret role.
-- public.list_chat_messages returns the two columns at the end.
--
-- Idempotent.

do $$
begin
  set local lock_timeout = '15s';

  alter table public.messages
    add column if not exists asked_player_id uuid null
      references public.players(id) on delete set null,
    add column if not exists reply_to_id uuid null
      references public.messages(id) on delete set null;

  if not exists (
    select 1
    from pg_constraint c
    where c.conrelid = 'public.messages'::regclass
      and c.conname = 'messages_question_or_reply_check'
  ) then
    alter table public.messages
      add constraint messages_question_or_reply_check
      check (asked_player_id is null or reply_to_id is null);
  end if;
end
$$;

create index if not exists idx_messages_reply_to_id
on public.messages using btree (reply_to_id);

-- Covers the asked_player_id foreign key and the per-target ask cooldown.
create index if not exists idx_messages_asked_player_sender_created
on public.messages using btree (asked_player_id, player_id, created_at desc);

drop function if exists public.send_chat_message(uuid, uuid, text);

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

  if char_length(v_content) < 1 or char_length(v_content) > 500 then
    raise exception using errcode = '22023', message = 'INVALID_CHAT_CONTENT';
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

drop function if exists public.list_chat_messages(uuid, uuid, timestamp with time zone, uuid, integer);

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
  order by m.created_at desc, m.id desc
  limit v_limit;
end;
$function$;

revoke execute on function public.send_chat_message(uuid, uuid, text, uuid, uuid) from public, anon;
revoke execute on function public.list_chat_messages(uuid, uuid, timestamp with time zone, uuid, integer) from public, anon;

grant execute on function public.send_chat_message(uuid, uuid, text, uuid, uuid) to authenticated, postgres, service_role;
grant execute on function public.list_chat_messages(uuid, uuid, timestamp with time zone, uuid, integer) to authenticated, postgres, service_role;

notify pgrst, 'reload schema';
