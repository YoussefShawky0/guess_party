-- Keep earned badges while reporting the current stats counters.

create table if not exists private.player_badges (
  user_id uuid not null references auth.users(id) on delete cascade,
  badge_id text not null check (badge_id in (
    'firstGame', 'regular', 'veteran', 'champion', 'masterOfDisguise', 'detective'
  )),
  earned_at timestamptz not null default now(),
  primary key (user_id, badge_id)
);

alter table private.player_badges enable row level security;
revoke all privileges on table private.player_badges from public, anon, authenticated, service_role;
comment on table private.player_badges is 'Badges earned by an account, kept when stats change.';

create or replace function private.player_stats(p_user_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path to ''
as $$
declare
  v_result jsonb;
begin
  with my_games as (
    -- Every finished game, in either mode, with a finalized round I played.
    select p.id as player_id, p.room_id, coalesce(p.score, 0) as score,
           r.game_mode = 'online' as is_online
    from public.players p
    join public.rooms r on r.id = p.room_id
    where p.user_id = p_user_id
      and r.status = 'finished'
      and r.game_mode in ('online', 'local')
      and exists (
        select 1
        from public.round_participants rp
        join public.rounds rd on rd.id = rp.round_id
        where rp.player_id = p.id
          and rd.scores_finalized_at is not null
      )
  ),
  me as (
    select player_id, room_id, score from my_games where is_online
  ),
  room_top as (
    select p.room_id, max(coalesce(p.score, 0)) as top_score
    from public.players p
    where p.room_id in (select room_id from me)
    group by p.room_id
  ),
  all_my_rounds as (
    select rd.id as round_id, rd.imposter_player_id, g.player_id, g.is_online
    from my_games g
    join public.round_participants rp on rp.player_id = g.player_id
    join public.rounds rd on rd.id = rp.round_id
    where rd.scores_finalized_at is not null
  ),
  my_rounds as (
    select round_id, imposter_player_id, player_id
    from all_my_rounds where is_online
  ),
  vote_counts as (
    select v.round_id, v.voted_player_id, count(*)::integer as votes
    from public.votes v
    where v.round_id in (select round_id from my_rounds)
    group by v.round_id, v.voted_player_id
  ),
  my_imposter_rounds as (
    select
      mr.round_id,
      coalesce((
        select vc.votes from vote_counts vc
        where vc.round_id = mr.round_id
          and vc.voted_player_id = mr.imposter_player_id
      ), 0) as imposter_votes,
      coalesce((
        select max(vc.votes) from vote_counts vc
        where vc.round_id = mr.round_id
      ), 0) as top_votes
    from my_rounds mr
    where mr.imposter_player_id = mr.player_id
  ),
  imposter_outcomes as (
    select
      ir.round_id,
      ir.top_votes > 0
        and ir.imposter_votes = ir.top_votes
        and (
          select count(*) from vote_counts vc
          where vc.round_id = ir.round_id
            and vc.votes = ir.top_votes
        ) = 1 as caught
    from my_imposter_rounds ir
  )
  select jsonb_build_object(
    'games_played', (select count(*) from my_games),
    'games_won', (
      select count(*) from me m
      join room_top t on t.room_id = m.room_id
      where t.top_score > 0 and m.score = t.top_score
    ),
    'rounds_played', (select count(*) from all_my_rounds),
    'rounds_as_imposter', (select count(*) from imposter_outcomes),
    'imposter_escapes', (select count(*) from imposter_outcomes where not caught),
    'correct_votes', (
      select count(*) from public.votes v
      join my_rounds mr
        on mr.round_id = v.round_id
       and v.voter_player_id = mr.player_id
       and v.voted_player_id = mr.imposter_player_id
    )
  )
  into v_result;

  return v_result;
end;
$$;

revoke all on function private.player_stats(uuid) from public, anon, authenticated, service_role;

-- The order matches the app enum, including badges whose thresholds no longer hold.
create or replace function private.badge_eligibility(p_stats jsonb)
returns table (badge_id text, badge_order integer, eligible boolean)
language sql
immutable
set search_path to ''
as $$
  select b.badge_id, b.badge_order,
         coalesce((p_stats ->> b.stat_key)::bigint >= b.threshold, false)
  from (values
    ('firstGame',        1, 'games_played',      1),
    ('regular',          2, 'games_played',     10),
    ('veteran',          3, 'games_played',     50),
    ('champion',         4, 'games_won',        10),
    ('masterOfDisguise', 5, 'imposter_escapes',  5),
    ('detective',        6, 'correct_votes',    20)
  ) as b(badge_id, badge_order, stat_key, threshold);
$$;

revoke all on function private.badge_eligibility(jsonb) from public, anon, authenticated, service_role;

create or replace function public.get_my_stats()
returns jsonb
language plpgsql
volatile
security definer
set search_path to ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_stats jsonb;
  v_missing text[];
  v_badges jsonb;
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  v_stats := private.player_stats(v_user_id);

  select array_agg(b.badge_id order by b.badge_order) into v_missing
  from private.badge_eligibility(v_stats) b
  where b.eligible
    and not exists (
      select 1 from private.player_badges pb
      where pb.user_id = v_user_id and pb.badge_id = b.badge_id
    );

  if v_missing is not null then
    -- Protect the FK check against concurrent account deletion.
    perform 1 from auth.users u where u.id = v_user_id for key share;
    if not found then
      return v_stats || '{"badges":[]}'::jsonb;
    end if;

    insert into private.player_badges (user_id, badge_id)
    select v_user_id, b.badge_id
    from unnest(v_missing) with ordinality as b(badge_id, badge_order)
    order by b.badge_order
    on conflict (user_id, badge_id) do nothing;
  end if;

  select coalesce(jsonb_agg(pb.badge_id order by b.badge_order), '[]'::jsonb)
    into v_badges
  from private.player_badges pb
  join private.badge_eligibility(v_stats) b on b.badge_id = pb.badge_id
  where pb.user_id = v_user_id;

  return v_stats || jsonb_build_object('badges', v_badges);
end;
$$;

revoke all on function public.get_my_stats() from public, anon;
grant execute on function public.get_my_stats() to authenticated;

-- One-time backfill. Use the former game and win counts, including games
-- without a finalized round. Escapes and correct votes still require a
-- finalized Online round the player participated in. Kept private so the
-- migration contract test can run the same statement against its fixtures.
create or replace function private.backfill_player_badges()
returns void
language sql
volatile
set search_path to ''
as $$
with finished_players as (
  select p.id as player_id, p.user_id, r.game_mode = 'online' as is_online,
         coalesce(p.score, 0) as score,
         max(coalesce(p.score, 0)) over (partition by p.room_id) as top_score
  from public.players p
  join public.rooms r on r.id = p.room_id
  where r.status = 'finished' and r.game_mode in ('online', 'local')
),
game_stats as (
  select fp.user_id, count(*) as games_played,
         count(*) filter (where fp.is_online and fp.top_score > 0 and fp.score = fp.top_score) as games_won
  from finished_players fp
  where fp.user_id is not null
  group by fp.user_id
),
online_rounds as (
  select rd.id as round_id, rd.imposter_player_id, fp.player_id, fp.user_id
  from finished_players fp
  join public.round_participants rp on rp.player_id = fp.player_id
  join public.rounds rd on rd.id = rp.round_id
  where fp.is_online and fp.user_id is not null and rd.scores_finalized_at is not null
),
imposter_rounds as (
  select distinct mr.round_id, mr.imposter_player_id
  from online_rounds mr
  where mr.player_id = mr.imposter_player_id
),
vote_counts as (
  select v.round_id, v.voted_player_id, count(*) as votes
  from public.votes v
  join imposter_rounds ir on ir.round_id = v.round_id
  group by v.round_id, v.voted_player_id
),
caught_rounds as (
  select ir.round_id
  from imposter_rounds ir
  join vote_counts iv on iv.round_id = ir.round_id and iv.voted_player_id = ir.imposter_player_id
  where not exists (
    select 1 from vote_counts other
    where other.round_id = iv.round_id
      and other.voted_player_id <> iv.voted_player_id
      and other.votes >= iv.votes
  )
),
round_stats as (
  select mr.user_id,
         count(*) filter (where mr.player_id = mr.imposter_player_id and cr.round_id is null) as imposter_escapes,
         count(v.round_id) as correct_votes
  from online_rounds mr
  left join caught_rounds cr on cr.round_id = mr.round_id
  left join public.votes v on v.round_id = mr.round_id
    and v.voter_player_id = mr.player_id and v.voted_player_id = mr.imposter_player_id
  group by mr.user_id
)
insert into private.player_badges (user_id, badge_id)
select u.id, b.badge_id
from game_stats g
join auth.users u on u.id = g.user_id
left join round_stats rs on rs.user_id = u.id
cross join lateral private.badge_eligibility(jsonb_build_object(
  'games_played', g.games_played,
  'games_won', g.games_won,
  'imposter_escapes', rs.imposter_escapes,
  'correct_votes', rs.correct_votes
)) b
where b.eligible
order by u.id, b.badge_order
on conflict (user_id, badge_id) do nothing;
$$;

revoke all on function private.backfill_player_badges() from public, anon, authenticated, service_role;

select private.backfill_player_badges();

notify pgrst, 'reload schema';
