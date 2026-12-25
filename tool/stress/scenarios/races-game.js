// Part 2a: gameplay races. Each race runs [reps] times on fresh rooms.
import { readyRoom, startRound, toVoting, vote, pickTarget, together, okCount, codes, teardown, must } from '../lib/room.js';
import { makeBots } from '../lib/users.js';
import { votesOf } from '../lib/db.js';

const finalize = (bot, roundId, reason = 'host_skip') => bot.rpc('finalize_voting', { p_round_id: roundId, p_reason: reason });

async function votingRoom(ctx, rng, n) {
  const s = await readyRoom(ctx, rng, n, { maxPlayers: Math.max(4, n), prefix: 'rv' });
  const { roundId, truth } = await startRound(ctx, s);
  await toVoting(s, roundId);
  return { ...s, roundId, truth };
}

export const gameRaces = [
  {
    name: 'race: 10 votes at the same instant as finalize',
    async run(ctx, rng) {
      const s = await votingRoom(ctx, rng, 10);
      try {
        let snapshot = null;
        const res = await together([
          async () => {
            const r = await finalize(s.host, s.roundId);
            snapshot = await votesOf(ctx.db, s.roundId); // the votes finalize could have scored
            return r;
          },
          ...s.bots.map((b) => () => vote(b, s.roundId, pickTarget(rng, s.truth.participants, b.playerId))),
        ]);
        must(res[0], 'finalize_voting');
        ctx.voteSnapshots.set(s.roundId, snapshot);
        const accepted = res.slice(1).filter((r) => !r.error).length;
        ctx.findings.info('votes vs finalize outcome', { accepted, inSnapshot: snapshot.length, codes: codes(res.slice(1)) }, { key: `vvf-${accepted}-${snapshot.length}` });
      } finally {
        await teardown(s.bots);
      }
    },
  },
  {
    // finalize_voting holds the rooms row (lock_room) and then updates every
    // participant's players row; a heartbeat holds its players row and then
    // asks for the rooms row (enforce_room_capacity ... for update).
    name: 'race: heartbeats at the same instant as finalize',
    async run(ctx, rng) {
      const s = await votingRoom(ctx, rng, 10);
      try {
        await Promise.all(s.bots.map((b) => vote(b, s.roundId, pickTarget(rng, s.truth.participants, b.playerId))));
        const res = await together([
          () => finalize(s.host, s.roundId, 'all_votes'),
          ...s.bots.map((b) => () => b.setPresence(true)),
          ...s.bots.map((b) => () => b.setPresence(true)),
        ]);
        const errors = res.map((r) => r?.error?.message ?? r?.code ?? null).filter(Boolean);
        ctx.findings.expect(!res[0].error, 'finalize_voting failed while players sent heartbeats', { finalize: res[0].code, status: res[0].status, errors });
        ctx.findings.expect(errors.length === 0, 'Heartbeats failed while finalize_voting ran', { errors, statuses: res.map((r) => r?.status) });
      } finally {
        await teardown(s.bots);
      }
    },
  },
  {
    name: 'race: two finalizes',
    async run(ctx, rng) {
      const s = await votingRoom(ctx, rng, 5);
      try {
        await Promise.all(s.bots.map((b) => vote(b, s.roundId, pickTarget(rng, s.truth.participants, b.playerId))));
        const [a, b] = await together([() => finalize(s.host, s.roundId, 'all_votes'), () => finalize(s.host, s.roundId, 'all_votes')]);
        const fresh = [a, b].filter((r) => r.data && r.data.already_finalized === false).length;
        ctx.findings.expect(!a.error && !b.error && fresh === 1, 'Two finalizes: not exactly one real finalization', { a: a.data ?? a.code, b: b.data ?? b.code });
        ctx.findings.expect(JSON.stringify(a.data?.scores) === JSON.stringify(b.data?.scores), 'Two finalizes returned different scores', { a: a.data, b: b.data });
      } finally {
        await teardown(s.bots);
      }
    },
  },
  {
    name: 'race: advance + finalize',
    async run(ctx, rng) {
      const s = await readyRoom(ctx, rng, 4, { prefix: 'ra' });
      try {
        const { roundId } = await startRound(ctx, s);
        const [adv, fin] = await together([
          () => s.host.rpc('advance_to_voting', { p_round_id: roundId }),
          () => finalize(s.host, roundId),
        ]);
        ctx.findings.expect(!adv.error, 'advance_to_voting failed while racing finalize', adv.code);
        ctx.findings.expect(!fin.error || fin.code === 'VOTING_PHASE_REQUIRED', 'finalize racing advance failed oddly', fin.code);
        if (fin.error) must(await finalize(s.host, roundId), 'finalize after advance');
        const phase = (await ctx.db.one('select phase from public.rounds where id = $1', [roundId])).phase;
        ctx.findings.expect(phase === 'results', 'Round not in results after advance + finalize', { phase });
      } finally {
        await teardown(s.bots);
      }
    },
  },
  {
    name: 'race: create_next_round twice',
    async run(ctx, rng) {
      const s = await votingRoom(ctx, rng, 4);
      try {
        must(await finalize(s.host, s.roundId), 'finalize');
        const res = await together([
          () => s.host.rpc('create_next_round', { p_room_id: s.room.id, p_expected_round_number: 2 }),
          () => s.host.rpc('create_next_round', { p_room_id: s.room.id, p_expected_round_number: 2 }),
          () => s.guests[0].rpc('create_next_round', { p_room_id: s.room.id, p_expected_round_number: 2 }),
          () => s.host.rpc('create_next_round', { p_room_id: s.room.id, p_expected_round_number: 3 }),
        ]);
        ctx.findings.expect(!res[0].error && res[0].data === res[1].data, 'create_next_round twice gave different results', codes(res));
        ctx.findings.expect(res[2].code === 'HOST_REQUIRED', 'A guest could create the next round', res[2].data ?? res[2].code);
        ctx.findings.expect(!!res[3].error, 'create_next_round skipped a round number', res[3].data);
      } finally {
        await teardown(s.bots);
      }
    },
  },
  {
    name: 'race: start twice (and a late join)',
    async run(ctx, rng) {
      const s = await readyRoom(ctx, rng, 4, { prefix: 'rs' });
      const [late] = await makeBots(ctx, 1, { prefix: 'late' });
      try {
        const res = await together([
          () => s.host.rpc('start_game', { p_room_id: s.room.id }),
          () => s.host.rpc('start_game', { p_room_id: s.room.id }),
          () => late.rpc('join_room', { p_room_code: s.room.room_code, p_username: late.name, p_avatar_id: 'a02' }),
        ]);
        ctx.findings.expect(okCount(res.slice(0, 2)) === 2 && res[0].data === res[1].data, 'start_game twice gave different rounds', codes(res));
        if (!res[2].error) {
          const inRound = await ctx.db.one('select count(*)::int as n from public.round_participants where round_id = $1 and player_id = $2', [res[0].data, res[2].data.player.id]);
          ctx.findings.expect(inRound.n === 1, 'A player who joined before start is not in round 1', { player: res[2].data.player.id });
        } else {
          ctx.findings.expect(res[2].code === 'ROOM_ALREADY_STARTED', 'Join racing start failed oddly', res[2].code);
        }
      } finally {
        await teardown([...s.bots, late]);
      }
    },
  },
];
