// Judges deferred realtime hits (leaks.js D1-D3) and late votes against the
// database's truth. Times: the receive time on this machine against the
// round's scores_finalized_at (same host clock as the DB container).
// A payload that arrives after finalization cannot leak anything new.

export async function judgeLeaks(ctx, stepLabel) {
  const f = ctx.findings;
  const hits = ctx.leaks.drainDeferred();
  if (!hits.length) return { judged: 0 };
  const rows = hits.map((h) => ({
    rule: h.rule,
    user_id: h.receiver.userId,
    name: h.receiver.name,
    scenario: h.receiver.scenario,
    character_id: h.characterId ?? null,
    round_id: h.roundId ?? null,
    room_id: h.roomId ?? null,
    voter: h.voter ?? null,
    tbl: h.table,
    recv_at: new Date(h.receivedAt).toISOString(),
  }));
  const verdict = await ctx.db.q(
    `with h as (
       select * from jsonb_to_recordset($1::jsonb) as x(rule text, user_id uuid, name text, scenario text, character_id uuid,
         round_id uuid, room_id uuid, voter uuid, tbl text, recv_at timestamptz)
     )
     select h.*, 'word reached the imposter before results' as why, rd.id as leaked_round
       from h join public.rounds rd on rd.character_id = h.character_id
       join public.players imp on imp.id = rd.imposter_player_id and imp.user_id = h.user_id
      where h.rule = 'D1' and rd.created_at <= h.recv_at and (rd.scores_finalized_at is null or h.recv_at < rd.scores_finalized_at)
     union all
     select h.*, 'word reached a non-member of the room before results', rd.id
       from h join public.rounds rd on rd.character_id = h.character_id
      where h.rule = 'D1' and rd.created_at <= h.recv_at and (rd.scores_finalized_at is null or h.recv_at < rd.scores_finalized_at)
        and not exists (select 1 from public.players p where p.room_id = rd.room_id and p.user_id = h.user_id)
        and not exists (select 1 from public.players p join public.rounds r2 on r2.room_id = p.room_id
                        where p.user_id = h.user_id and r2.character_id = h.character_id)
     union all
     select h.*, 'another player''s vote arrived before results', rd.id
       from h join public.rounds rd on rd.id = h.round_id
      where h.rule = 'D2' and (rd.scores_finalized_at is null or h.recv_at < rd.scores_finalized_at)
     union all
     select h.*, 'payload about a room the receiver never joined', null
       from h left join public.rounds rd on rd.id = h.round_id
      where h.rule = 'D3'
        and coalesce(h.room_id, rd.room_id) is not null
        and not exists (select 1 from public.players p where p.room_id = coalesce(h.room_id, rd.room_id) and p.user_id = h.user_id)`,
    [JSON.stringify(rows)],
  );
  for (const v of verdict) {
    f.fail(`Realtime leak ${v.rule}: ${v.why}`, { step: stepLabel, hit: v }, { scenario: v.scenario, key: `leak-${v.rule}-${v.why}-${v.tbl}` });
  }
  f.checks += hits.length;
  return { judged: hits.length, leaks: verdict.length };
}

/**
 * A vote present now but absent from the snapshot taken right after
 * finalize_voting returned committed into a finalized round: it is in the
 * table but was never scored.
 */
export async function judgeLateVotes(ctx, stepLabel) {
  const f = ctx.findings;
  const entries = [...ctx.voteSnapshots.entries()];
  ctx.voteSnapshots.clear();
  for (const [roundId, snapshot] of entries) {
    const now = await ctx.db.q(
      `select v.id, v.voter_player_id, v.voted_player_id, v.created_at, rd.room_id, rd.scores_finalized_at
       from public.votes v join public.rounds rd on rd.id = v.round_id where v.round_id = $1`,
      [roundId],
    );
    const known = new Map(snapshot.map((v) => [v.id, v.voted_player_id]));
    const late = now.filter((v) => !known.has(v.id) || known.get(v.id) !== v.voted_player_id);
    f.checks += 1;
    if (late.length) {
      f.fail(
        'Vote written after finalize_voting (never scored)',
        { step: stepLabel, round: roundId, snapshotAtFinalize: snapshot, lateRows: late },
        { scenario: f.ownerOf(late[0].room_id), key: `latevote-${roundId}` },
      );
    }
  }
  return entries.length;
}
