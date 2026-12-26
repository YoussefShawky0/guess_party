// Invariants by SQL. They run after every step and decide pass or fail.
// Each query returns violating rows (with room_id where it applies), so a
// hit is blamed on the scenario that created the room.
//
// Scoped exception (always listed, never silent): rooms where a scenario
// deleted an account mid-game. Deletion cascades that player's votes and sets
// rounds.imposter_player_id to null by design (20260718211146), so score
// recomputation and "imposter is a participant" cannot hold there.

export const INVARIANTS = [
  {
    name: 'one round per room and number, numbers contiguous, current_round matches',
    sql: `select r.id as room_id, r.current_round, count(rd.id) as rounds, max(rd.round_number) as max_no,
                 count(distinct rd.round_number) as distinct_no
          from public.rooms r left join public.rounds rd on rd.room_id = r.id
          group by r.id
          having count(rd.id) <> count(distinct rd.round_number)
              or coalesce(max(rd.round_number), 0) <> count(rd.id)
              or coalesce(r.current_round, 0) <> count(rd.id)
              or count(rd.id) > r.max_rounds
              or (r.status = 'active' and count(rd.id) = 0)`,
  },
  {
    name: 'exactly one imposter per round, and the imposter is a participant',
    deletionAware: true,
    sql: `select rd.room_id, rd.id as round_id, rd.imposter_player_id,
                 (select count(*) from public.round_participants rp where rp.round_id = rd.id) as participants
          from public.rounds rd
          where rd.imposter_player_id is null
             or not exists (select 1 from public.round_participants rp
                            where rp.round_id = rd.id and rp.player_id = rd.imposter_player_id)
             or (select count(*) from public.round_participants rp where rp.round_id = rd.id) < 4`,
  },
  {
    name: 'votes: one per voter and round, never for self, both are participants',
    sql: `select rd.room_id, v.round_id, v.voter_player_id, count(*) as n, bool_or(v.voter_player_id = v.voted_player_id) as self_vote,
                 bool_and(exists (select 1 from public.round_participants rp where rp.round_id = v.round_id and rp.player_id = v.voter_player_id)) as voter_ok,
                 bool_and(exists (select 1 from public.round_participants rp where rp.round_id = v.round_id and rp.player_id = v.voted_player_id)) as target_ok
          from public.votes v join public.rounds rd on rd.id = v.round_id
          group by rd.room_id, v.round_id, v.voter_player_id
          having count(*) > 1 or bool_or(v.voter_player_id = v.voted_player_id)
              or not bool_and(exists (select 1 from public.round_participants rp where rp.round_id = v.round_id and rp.player_id = v.voter_player_id))
              or not bool_and(exists (select 1 from public.round_participants rp where rp.round_id = v.round_id and rp.player_id = v.voted_player_id))`,
  },
  // No "vote created after finalize" check on timestamps: created_at and
  // scores_finalized_at are both now() = transaction START, so a vote that
  // took its lock first and was scored can still carry the later stamp.
  // Late votes are judged by verdicts.judgeLateVotes (snapshot taken when
  // finalize_voting returned) plus the score recompute below.
  {
    name: "players' scores equal what votes and results give (finalize_voting's exact rule)",
    deletionAware: true,
    sql: `with tally as (
            select rd.id as round_id, rd.room_id, rd.imposter_player_id as imp,
                   coalesce((select max(c) from (select count(*) c from public.votes v where v.round_id = rd.id group by v.voted_player_id) t), 0) as top,
                   (select count(*) from (select count(*) c from public.votes v where v.round_id = rd.id group by v.voted_player_id) t
                     where t.c = (select max(c2) from (select count(*) c2 from public.votes v2 where v2.round_id = rd.id group by v2.voted_player_id) t2)) as top_n,
                   (select count(*) from public.votes v where v.round_id = rd.id and v.voted_player_id = rd.imposter_player_id) as imp_votes
            from public.rounds rd where rd.scores_finalized_at is not null
          ), expected as (
            select p.id as player_id, p.room_id, coalesce(p.score, 0) as score,
                   coalesce(sum(
                     case when p.id is distinct from t.imp
                           and exists (select 1 from public.votes v where v.round_id = t.round_id and v.voter_player_id = p.id and v.voted_player_id = t.imp) then 10 else 0 end
                     + case when p.id = t.imp and not (t.top > 0 and t.top_n = 1 and t.imp_votes = t.top) then 20 else 0 end
                   ), 0) as expected
            from public.players p
            left join public.round_participants rp on rp.player_id = p.id
            left join tally t on t.round_id = rp.round_id
            join public.rooms r on r.id = p.room_id and r.game_mode = 'online'
            group by p.id
          )
          select room_id, player_id, score, expected from expected where score <> expected`,
  },
  {
    name: 'online players never exceed max_players',
    sql: `select r.id as room_id, r.max_players, count(p.id) as online
          from public.rooms r join public.players p on p.room_id = r.id and p.is_online is true
          group by r.id having count(p.id) > r.max_players`,
  },
  {
    name: 'every living room has exactly one host, online, a member, and rooms.host_id agrees',
    sql: `select r.id as room_id, r.status, r.host_id,
                 count(p.id) filter (where p.is_host) as hosts,
                 count(p.id) filter (where p.is_host and p.is_online) as online_hosts,
                 count(p.id) filter (where p.is_online) as online,
                 bool_or(p.is_host and p.user_id = r.host_id) as host_id_matches
          from public.rooms r left join public.players p on p.room_id = r.id
          where r.game_mode = 'online' and r.status in ('waiting', 'active')
          group by r.id
          having count(p.id) filter (where p.is_host) <> 1
              or count(p.id) filter (where p.is_host and p.is_online) <> 1
              or not coalesce(bool_or(p.is_host and p.user_id = r.host_id), false)`,
  },
  {
    name: 'no word repeated in a room before the pool is used up',
    sql: `with k as (select category, count(*) as words from public.characters where is_active is true group by category),
          seq as (select rd.room_id, rd.round_number, rd.character_id, r.category,
                         lag(rd.character_id) over (partition by rd.room_id order by rd.round_number) as prev
                  from public.rounds rd join public.rooms r on r.id = rd.room_id)
          select s.room_id, s.round_number, s.character_id, s.category, k.words
          from seq s join k on k.category = s.category
          where (k.words >= 2 and s.character_id = s.prev)
             or (s.round_number <= k.words - 1 and exists (
                   select 1 from seq s2 where s2.room_id = s.room_id and s2.round_number < s.round_number
                     and s2.character_id = s.character_id))
             or not exists (select 1 from public.characters c where c.id = s.character_id and c.category = s.category)`,
  },
  {
    name: 'rooms.used_character_ids stays [] (the word history is private)',
    sql: `select id as room_id, used_character_ids from public.rooms where coalesce(used_character_ids, '[]'::jsonb) <> '[]'::jsonb`,
  },
  {
    name: 'phase and finalization agree (results <=> scores_finalized_at, revealed)',
    sql: `select room_id, id as round_id, phase, scores_finalized_at, imposter_revealed from public.rounds
          where (phase = 'results') <> (scores_finalized_at is not null)
             or (phase = 'results' and imposter_revealed is not true)`,
  },
  {
    name: 'chat rate limit holds: at most 5 messages per player in any 10 s',
    sql: `select m.room_id, m.player_id, m.created_at, count(*) as in_window
          from public.messages m join public.messages m2
            on m2.player_id = m.player_id and m2.created_at >= m.created_at and m2.created_at < m.created_at + interval '10 seconds'
          group by m.id, m.room_id, m.player_id, m.created_at having count(*) > 5`,
  },
  {
    name: 'chat rows belong to their room and round, sender is a member',
    sql: `select m.room_id, m.id as message_id from public.messages m
          left join public.rounds rd on rd.id = m.round_id
          left join public.players p on p.id = m.player_id
          where rd.room_id is distinct from m.room_id or p.room_id is distinct from m.room_id`,
  },
  {
    name: 'cups: at most 12 active members, one cup game per room, points and places follow the scores',
    sql: `select null::uuid as room_id, c.id as cup_id, 'members' as what, count(*) as n
            from public.cups c join public.cup_members m on m.cup_id = c.id and m.user_id is not null and m.left_at is null
            group by c.id having count(*) > 12
          union all
          select g.room_id, g.cup_id, 'points/place', count(*)
            from public.cup_results cr join public.cup_games g on g.id = cr.cup_game_id
            join public.cup_members m on m.id = cr.member_id
            join public.players p on p.room_id = g.room_id and p.user_id = m.user_id
            where cr.points <> case when coalesce(p.score, 0) > 0 then greatest(4 - cr.place, 0) else 0 end
               or cr.place <> 1 + (select count(*) from public.cup_results cr2
                                   join public.cup_members m2 on m2.id = cr2.member_id
                                   join public.players p2 on p2.room_id = g.room_id and p2.user_id = m2.user_id
                                   where cr2.cup_game_id = cr.cup_game_id and coalesce(p2.score, 0) > coalesce(p.score, 0))
            group by g.room_id, g.cup_id`,
  },
  {
    name: 'weekly challenges: every award has its metric at or above target',
    sql: `select null::uuid as room_id, w.user_id, w.week_start, w.challenge_key, m.metrics ->> w.challenge_key as metric, c.target
          from public.weekly_challenge_results w
          cross join lateral private.weekly_challenge_metrics(w.user_id, w.week_start, w.week_start) m
          join lateral private.weekly_challenge_rotation(w.week_start) c on c.challenge_key = w.challenge_key
          where m.week_start = w.week_start and coalesce((m.metrics ->> w.challenge_key)::bigint, 0) < c.target`,
  },
];

const IDENTITY = /^(id|.*_id|round_number|challenge_key|week_start|what)$/;

/** The columns that name a broken row (ids), not the values that drift (scores, counts). */
export function rowIdentity(row) {
  const parts = Object.keys(row).filter((k) => IDENTITY.test(k)).sort().map((k) => `${k}=${row[k] instanceof Date ? row[k].toISOString() : row[k]}`);
  return parts.length ? parts.join('|') : JSON.stringify(row);
}

export async function checkInvariants(ctx, stepLabel) {
  const f = ctx.findings;
  const results = [];
  // Invariants run after every step; a row already reported is not new.
  ctx.seenInvariantRows ??= new Set();
  for (const inv of INVARIANTS) {
    let rows;
    try {
      rows = await ctx.db.q(inv.sql);
    } catch (error) {
      f.fail(`Invariant query failed: ${inv.name}`, String(error.message), { key: `invq-${inv.name}` });
      continue;
    }
    f.checks += 1;
    const excused = inv.deletionAware ? rows.filter((r) => ctx.deletedRooms.has(r.room_id)) : [];
    const real = rows.filter((r) => !excused.includes(r));
    if (excused.length) {
      f.exception(`${inv.name} (rooms with a deleted account)`, { step: stepLabel, rows: excused.slice(0, 10) }, { key: `exc-${inv.name}`, once: true });
    }
    const fresh = real.filter((row) => {
      const id = `${inv.name}|${rowIdentity(row)}`;
      if (ctx.seenInvariantRows.has(id)) return false;
      ctx.seenInvariantRows.add(id);
      return true;
    });
    // One finding per invariant and room; count = distinct broken rows in it.
    for (const row of fresh) {
      const scenario = row.room_id ? f.ownerOf(row.room_id) : f.scenario;
      f.fail(`Invariant broken: ${inv.name}`, { step: stepLabel, firstRow: row }, { scenario, key: `inv-${inv.name}-${row.room_id ?? rowIdentity(row)}` });
    }
    results.push({ name: inv.name, violations: real.length, excused: excused.length });
  }
  return results;
}
