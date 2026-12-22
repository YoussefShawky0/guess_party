-- 008 Weekly challenges (specs/008-weekly-challenges/plan.md).
--
-- Sync derives progress from finalized Online rounds. Only earned challenges
-- are stored. The result key makes sync idempotent and keeps awards after
-- friendship changes, without adding work to any gameplay write.

create table if not exists public.weekly_challenge_results (
  user_id uuid not null references auth.users(id) on delete cascade,
  week_start date not null,
  challenge_key text not null,
  earned_at timestamptz not null default pg_catalog.now(),
  primary key (user_id, week_start, challenge_key)
);

alter table public.weekly_challenge_results enable row level security;
revoke all on table public.weekly_challenge_results from public, anon, authenticated, service_role;

create or replace function private.weekly_challenge_week_start(p_instant timestamptz)
returns date
language sql
immutable
strict
set search_path to ''
as $$
  select pg_catalog.date_trunc('week', (p_instant at time zone 'Africa/Cairo')
    + interval '2 days')::date - 2;
$$;

create or replace function private.weekly_challenge_week_bounds(p_week_start date)
returns table (starts_at timestamptz, ends_at timestamptz)
language sql
immutable
strict
set search_path to ''
as $$
  select p_week_start::timestamp at time zone 'Africa/Cairo',
         (p_week_start + 7)::timestamp at time zone 'Africa/Cairo';
$$;

create or replace function private.weekly_challenge_rotation(p_week_start date)
returns table (sort_order integer, challenge_key text, target integer)
language sql
immutable
strict
set search_path to ''
as $$
  -- Keep this formula for these weeks if a future rotation starts on a new date.
  with week_index as (
    select pg_catalog.floor((p_week_start - date '2026-12-19') / 7.0)::integer as i
  ), slots as (
    select (i % 3 + 3) % 3 as play,
           (i % 2 + 2) % 2 as skill,
           ((i + pg_catalog.floor(i / 3.0)::integer) % 3 + 3) % 3 as together
    from week_index
  )
  select rotation.sort_order, rotation.challenge_key, rotation.target
  from slots s
  cross join (values
    (1, 0, 'play_rounds', 5),
    (1, 1, 'play_games', 2),
    (1, 2, 'play_categories', 2),
    (2, 0, 'spot_impostor', 2),
    (2, 1, 'score_points', 30),
    (3, 0, 'different_players', 3),
    (3, 1, 'games_with_friend', 1),
    (3, 2, 'different_friends', 2)
  ) as rotation(sort_order, slot, challenge_key, target)
  where rotation.slot = case rotation.sort_order when 1 then s.play when 2 then s.skill else s.together end
  order by rotation.sort_order;
$$;

create or replace function private.weekly_challenge_metrics(
  p_user_id uuid, p_first_week date, p_last_week date
)
returns table (week_start date, metrics jsonb)
language sql
stable
set search_path to ''
as $$
  with bounds as (
    select first_week.starts_at, last_week.ends_at
    from private.weekly_challenge_week_bounds(p_first_week) first_week
    cross join private.weekly_challenge_week_bounds(p_last_week) last_week
  ), window_rounds as materialized (
    select rd.id, rd.room_id, rd.round_number, rd.scores_finalized_at,
           rd.imposter_player_id, me.id as my_player_id, r.category
    from public.players me
    join public.round_participants rp on rp.player_id = me.id
    join public.rounds rd on rd.id = rp.round_id and rd.room_id = me.room_id
    join public.rooms r on r.id = me.room_id
    cross join bounds b
    where me.user_id = p_user_id and r.game_mode = 'online'
      and rd.scores_finalized_at >= b.starts_at
      and rd.scores_finalized_at < b.ends_at
  ), candidate_rooms as (
    select distinct wr.room_id, wr.my_player_id, wr.category
    from window_rounds wr
  ), candidate_rounds as (
    select wr.* from window_rounds wr
    union all
    -- A game's first two qualifying rounds can predate the entire sync window.
    select rd.id, rd.room_id, rd.round_number, rd.scores_finalized_at,
           rd.imposter_player_id, cr.my_player_id, cr.category
    from candidate_rooms cr
    join public.rounds rd on rd.room_id = cr.room_id
    join public.round_participants rp on rp.round_id = rd.id and rp.player_id = cr.my_player_id
    cross join bounds b
    where rd.scores_finalized_at < b.starts_at
  ), qualifying as materialized (
    select cr.id, cr.room_id, cr.category,
           private.weekly_challenge_week_start(cr.scores_finalized_at) as week_start,
           mine.voted_player_id = cr.imposter_player_id as spotted,
           case when mine.voted_player_id = cr.imposter_player_id then 10 else 0 end
           + case when cr.my_player_id = cr.imposter_player_id and not tally.caught
                  then 20 else 0 end as points,
           pg_catalog.row_number() over (
             partition by cr.room_id order by cr.scores_finalized_at, cr.round_number
           ) as round_position
    from candidate_rounds cr
    join public.votes mine on mine.round_id = cr.id and mine.voter_player_id = cr.my_player_id
    cross join lateral (
      -- Eligibility counts participant voters. Score against the recorded vote
      -- totals, exactly as finalize_voting does, including ties at the top.
      select pg_catalog.sum(t.participant_votes) as participant_votes,
             coalesce(
               pg_catalog.max(t.vote_count) filter (where t.voted_player_id = cr.imposter_player_id)
               > coalesce(pg_catalog.max(t.vote_count) filter (
                   where t.voted_player_id <> cr.imposter_player_id
                 ), 0),
               false
             ) as caught
      from (
        select v.voted_player_id, pg_catalog.count(*) as vote_count,
               pg_catalog.count(rp.player_id) as participant_votes
        from public.votes v
        left join public.round_participants rp on rp.round_id = v.round_id
          and rp.player_id = v.voter_player_id
        where v.round_id = cr.id
        group by v.voted_player_id
      ) t
    ) tally
    where tally.participant_votes >= 3
  ), accepted_friends as (
    select f.user_high as friend_id
    from public.friendships f
    where f.user_low = p_user_id and f.status = 'accepted'
    union all
    select f.user_low
    from public.friendships f
    where f.user_high = p_user_id and f.status = 'accepted'
  ), other_participants as materialized (
    select q.week_start, q.room_id, p.user_id, f.friend_id
    from qualifying q
    join public.round_participants rp on rp.round_id = q.id
    join public.players p on p.id = rp.player_id and p.room_id = q.room_id
    left join accepted_friends f on f.friend_id = p.user_id
    where p.user_id <> p_user_id
  ), friend_games as (
    select distinct shared.room_id
    from (
      select op.room_id, op.friend_id
      from other_participants op
      where op.friend_id is not null
      group by op.room_id, op.friend_id
      having pg_catalog.count(*) >= 3
    ) shared
  ), round_metrics as (
    select q.week_start,
           pg_catalog.count(*) as play_rounds,
           pg_catalog.count(distinct q.category) as play_categories,
           pg_catalog.count(*) filter (where q.spotted) as spot_impostor,
           pg_catalog.sum(q.points) as score_points,
           pg_catalog.count(*) filter (where q.round_position = 3) as play_games,
           pg_catalog.count(fg.room_id) filter (where q.round_position = 3) as games_with_friend
    from qualifying q
    left join friend_games fg on fg.room_id = q.room_id
    where q.week_start between p_first_week and p_last_week
    group by q.week_start
  ), participant_metrics as (
    select op.week_start,
           pg_catalog.count(distinct op.user_id) as different_players,
           pg_catalog.count(distinct op.friend_id) as different_friends
    from other_participants op
    where op.week_start between p_first_week and p_last_week
    group by op.week_start
  )
  select w.week_start, pg_catalog.jsonb_build_object(
    'play_rounds', coalesce(rm.play_rounds, 0),
    'play_games', coalesce(rm.play_games, 0),
    'play_categories', coalesce(rm.play_categories, 0),
    'spot_impostor', coalesce(rm.spot_impostor, 0),
    'score_points', coalesce(rm.score_points, 0),
    'games_with_friend', coalesce(rm.games_with_friend, 0),
    'different_players', coalesce(pm.different_players, 0),
    'different_friends', coalesce(pm.different_friends, 0)
  )
  from pg_catalog.generate_series(0, (p_last_week - p_first_week) / 7) as offsets(week_offset)
  cross join lateral (select p_first_week + 7 * offsets.week_offset as week_start) w
  left join round_metrics rm on rm.week_start = w.week_start
  left join participant_metrics pm on pm.week_start = w.week_start;
$$;

create or replace function public.sync_my_weekly_challenges()
returns jsonb
language plpgsql
volatile
security definer
set search_path to ''
as $$
declare
  v_me uuid := (select auth.uid());
  v_now timestamptz := pg_catalog.now();
  v_week date := private.weekly_challenge_week_start(v_now);
  v_progress jsonb;
  v_new_keys text[];
  v_earned_count integer;
  v_prior_streak integer;
  v_challenges jsonb;
  v_newly_earned jsonb;
begin
  if v_me is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  with weeks as materialized (
    select m.week_start, m.metrics
    from private.weekly_challenge_metrics(v_me, v_week - 28, v_week) m
  ), inserted as (
    insert into public.weekly_challenge_results (user_id, week_start, challenge_key)
    select v_me, w.week_start, c.challenge_key
    from weeks w
    cross join lateral private.weekly_challenge_rotation(w.week_start) c
    where (w.metrics ->> c.challenge_key)::bigint >= c.target
    order by w.week_start, c.challenge_key
    on conflict (user_id, week_start, challenge_key) do nothing
    returning week_start, challenge_key
  )
  select (select w.metrics from weeks w where w.week_start = v_week),
         array(select i.challenge_key from inserted i where i.week_start = v_week)
  into v_progress, v_new_keys;

  -- A separate statement also sees awards a concurrent sync committed while
  -- this call waited on a conflicting result key.
  with earned as materialized (
    select r.week_start, r.challenge_key
    from public.weekly_challenge_results r
    where r.user_id = v_me and r.week_start between v_week - 52 * 7 and v_week
  ), earned_by_week as (
    select e.week_start, pg_catalog.count(*) as earned_count
    from earned e
    group by e.week_start
  ), current_challenges as (
    select pg_catalog.jsonb_agg(pg_catalog.jsonb_build_object(
             'key', c.challenge_key,
             'progress', case when e.challenge_key is not null then c.target
                              else least((v_progress ->> c.challenge_key)::bigint, c.target) end,
             'target', c.target,
             'earned', e.challenge_key is not null
           ) order by c.sort_order) as challenges,
           coalesce(pg_catalog.jsonb_agg(c.challenge_key order by c.sort_order)
             filter (where c.challenge_key = any(v_new_keys)), '[]'::jsonb) as newly_earned
    from private.weekly_challenge_rotation(v_week) c
    left join earned e on e.week_start = v_week and e.challenge_key = c.challenge_key
  )
  select coalesce((select e.earned_count from earned_by_week e where e.week_start = v_week), 0),
         (
           select coalesce(pg_catalog.min(p.week_offset) filter (where coalesce(e.earned_count, 0) < 2), 53) - 1
           from pg_catalog.generate_series(1, 52) as p(week_offset)
           left join earned_by_week e on e.week_start = v_week - 7 * p.week_offset
         ),
         c.challenges, c.newly_earned
  into v_earned_count, v_prior_streak, v_challenges, v_newly_earned
  from current_challenges c;

  return pg_catalog.jsonb_build_object(
    'week_start', v_week,
    'ends_in_seconds', (
      select pg_catalog.ceil(extract(epoch from b.ends_at - v_now))::integer
      from private.weekly_challenge_week_bounds(v_week) b
    ),
    'streak', v_prior_streak + case when v_earned_count >= 2 then 1 else 0 end,
    'earned_count', v_earned_count,
    'challenges', v_challenges,
    'newly_earned', v_newly_earned
  );
end;
$$;

-- Supabase default privileges can grant EXECUTE to the Data API roles.
revoke all on function private.weekly_challenge_week_start(timestamptz) from public, anon, authenticated, service_role;
revoke all on function private.weekly_challenge_week_bounds(date) from public, anon, authenticated, service_role;
revoke all on function private.weekly_challenge_rotation(date) from public, anon, authenticated, service_role;
revoke all on function private.weekly_challenge_metrics(uuid, date, date) from public, anon, authenticated, service_role;
grant execute on function private.weekly_challenge_week_start(timestamptz) to postgres;
grant execute on function private.weekly_challenge_week_bounds(date) to postgres;
grant execute on function private.weekly_challenge_rotation(date) to postgres;
grant execute on function private.weekly_challenge_metrics(uuid, date, date) to postgres;

revoke all on function public.sync_my_weekly_challenges() from public, anon, authenticated, service_role;
grant execute on function public.sync_my_weekly_challenges() to authenticated, postgres, service_role;
