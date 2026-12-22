-- 007 Shared history between friends (specs/007-friend-history/plan.md).
--
-- Read only. Accepted friends can see finalized rounds they both played in
-- finished Online rooms, including rounds played before they became friends.
-- A score comparison requires both players in every finalized round.
-- The only vote counted is the caller's vote for the friend as impostor.

create or replace function public.get_friend_history(p_friend_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path to ''
as $$
declare
  v_me uuid := (select auth.uid());
  v_friend jsonb;
  v_result jsonb;
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  select private.friend_person(u.id, u.raw_user_meta_data) into v_friend
  from auth.users u
  join public.friendships f
    on f.user_low = least(v_me, p_friend_id)
   and f.user_high = greatest(v_me, p_friend_id)
  where u.id = p_friend_id
    and f.status = 'accepted'
    and not exists (
      select 1
      from public.user_blocks b
      where (b.blocker_id = v_me and b.blocked_id = p_friend_id)
         or (b.blocker_id = p_friend_id and b.blocked_id = v_me)
    );

  if v_friend is null then
    raise exception using errcode = '42501', message = 'NOT_FRIENDS';
  end if;

  with paired_rooms as (
    -- Each account has at most one player row per room.
    select r.id as room_id, r.category, me.id as my_player_id,
           friend.id as friend_player_id, coalesce(me.score, 0) as my_score,
           coalesce(friend.score, 0) as friend_score
    from public.players me
    join public.players friend on friend.room_id = me.room_id
      and friend.user_id = p_friend_id
    join public.rooms r on r.id = me.room_id
    where me.user_id = v_me and r.status = 'finished' and r.game_mode = 'online'
  ), finalized_rounds as (
    -- Keep unshared finalized rounds for the comparability denominator.
    select pr.room_id, rd.scores_finalized_at,
           mine.player_id is not null and theirs.player_id is not null as shared,
           rd.imposter_player_id = pr.friend_player_id as friend_imposter,
           rd.imposter_player_id = pr.friend_player_id and exists (
             select 1
             from public.votes v
             where v.round_id = rd.id
               and v.voter_player_id = pr.my_player_id
               and v.voted_player_id = pr.friend_player_id
           ) as identified
    from paired_rooms pr
    join public.rounds rd on rd.room_id = pr.room_id
    left join public.round_participants mine on mine.round_id = rd.id
      and mine.player_id = pr.my_player_id
    left join public.round_participants theirs on theirs.round_id = rd.id
      and theirs.player_id = pr.friend_player_id
    where rd.scores_finalized_at is not null
  ), shared_games as (
    select fr.room_id,
           pg_catalog.max(fr.scores_finalized_at) filter (where fr.shared) as played_at,
           pg_catalog.count(*) filter (where fr.shared) as shared_rounds,
           pg_catalog.bool_and(fr.shared) as comparable,
           pg_catalog.count(*) filter (where fr.shared and fr.friend_imposter) as friend_imposter_rounds,
           pg_catalog.count(*) filter (where fr.shared and fr.identified) as identified
    from finalized_rounds fr
    group by fr.room_id
    having pg_catalog.bool_or(fr.shared)
  ), recent_games as (
    select g.room_id, g.played_at, pg_catalog.jsonb_build_object(
      'played_at', g.played_at,
      'category', pr.category,
      'shared_rounds', g.shared_rounds,
      'comparable', g.comparable,
      'my_score', case when g.comparable then pr.my_score end,
      'friend_score', case when g.comparable then pr.friend_score end
    ) as game
    from shared_games g
    join paired_rooms pr on pr.room_id = g.room_id
    order by g.played_at desc, g.room_id
    limit 5
  )
  select pg_catalog.jsonb_build_object(
    'friend', v_friend,
    'games', pg_catalog.count(*),
    'rounds', coalesce(pg_catalog.sum(g.shared_rounds), 0),
    'comparable_games', pg_catalog.count(*) filter (where g.comparable),
    'ahead_me', pg_catalog.count(*) filter (where g.comparable and pr.my_score > pr.friend_score),
    'ahead_friend', pg_catalog.count(*) filter (where g.comparable and pr.my_score < pr.friend_score),
    'level', pg_catalog.count(*) filter (where g.comparable and pr.my_score = pr.friend_score),
    'identified', coalesce(pg_catalog.sum(g.identified), 0),
    'friend_imposter_rounds', coalesce(pg_catalog.sum(g.friend_imposter_rounds), 0),
    'last_played_at', pg_catalog.max(g.played_at),
    'recent', coalesce((
      select pg_catalog.jsonb_agg(rg.game order by rg.played_at desc, rg.room_id)
      from recent_games rg
    ), '[]'::jsonb)
  )
  into v_result
  from shared_games g
  join paired_rooms pr on pr.room_id = g.room_id;

  return v_result;
end;
$$;

-- Supabase default privileges grant EXECUTE to the Data API roles.
revoke all on function public.get_friend_history(uuid) from public, anon, authenticated, service_role;
grant execute on function public.get_friend_history(uuid) to authenticated, postgres, service_role;
