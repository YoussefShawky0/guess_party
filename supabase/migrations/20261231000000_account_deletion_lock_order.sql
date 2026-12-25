-- 015 Account deletion takes the round before the player.
--
-- Deleting a player updates every round where they were the imposter (foreign
-- key, ON DELETE SET NULL), so deletion went players row -> rounds row. A vote
-- or hint goes the other way since 20261229000000: rounds FOR SHARE, then its
-- own insert waits on the players row through the foreign key. Someone voting
-- while a player of the room deletes their account could deadlock, and one of
-- the two got an error.
--
-- Deletion now locks the rounds of the caller's unfinished rooms after the
-- room locks and before any players row: room -> rounds -> players, the same
-- order as finalize_voting. Rounds of finished rooms accept no votes or hints
-- from clients, so they need no lock.
--
-- Latest definition is 20261230000000_presence_lock_order.sql. Only the round
-- lock is new. CREATE OR REPLACE keeps the ACL.

create or replace function public.delete_current_account()
returns void
language plpgsql
security definer
set search_path = pg_catalog, public, auth
as $$
declare
  v_user_id uuid := (select auth.uid());
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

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
