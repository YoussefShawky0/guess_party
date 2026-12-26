-- Deleting an account now removes the rematch invites sent to it too.
--
-- Latest definition is 20270101000000_join_limits_and_stop_votes.sql. Only the
-- room_invites delete is new. Grants are kept by create or replace.
create or replace function public.delete_current_account()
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

  begin
    insert into private.code_attempts (user_id)
    values (v_user_id)
    on conflict (user_id) do nothing;
  exception when foreign_key_violation then
    -- Already deleted: nothing left to remove.
    return;
  end;

  perform 1
  from private.code_attempts a
  where a.user_id = v_user_id
  for update;

  -- Rematch invites hold a past username and have no foreign key to the
  -- account. They go before the room locks, the order respond_rematch_invite
  -- takes them in.
  delete from public.room_invites
  where user_id = v_user_id;

  perform private.lock_user_rooms(v_user_id);

  perform 1
  from public.rounds rd
  where rd.room_id in (
    select p.room_id
    from public.players p
    join public.rooms r on r.id = p.room_id
    where p.user_id = v_user_id
      and r.status is distinct from 'finished'
  )
  order by rd.id
  for update;

  -- Mark memberships offline first so the existing presence trigger can
  -- migrate host authority or finish empty rooms before rows are removed.
  update public.players
  set is_online = false,
      last_seen_at = now()
  where user_id = v_user_id
    and is_online is true
    and exists (
      select 1 from public.rooms r
      where r.id = players.room_id
        and r.status is distinct from 'finished'
    );

  -- Child gameplay/chat/moderation rows are removed by their existing player
  -- foreign-key cascades. Room rows remain and are reconciled by presence.
  delete from public.players
  where user_id = v_user_id;

  -- This is the only Auth deletion operation and preserves no reusable UID.
  delete from auth.users
  where id = v_user_id;
end;
$$;

-- Invites left behind by accounts that are already gone.
delete from public.room_invites i
where not exists (select 1 from auth.users u where u.id = i.user_id);
