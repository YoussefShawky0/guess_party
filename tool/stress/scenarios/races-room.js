// Part 2b: membership and presence races. These aim at the lock order:
// lock_room takes the advisory lock then the rooms row; a presence flip
// takes the players row, then the rooms row (enforce_room_capacity FOR
// UPDATE), then the advisory lock (reconcile). Deadlocks surface as 40P01 /
// 5xx and in pg_stat_database.deadlocks (checked after every step).
import { readyRoom, startRound, toVoting, vote, pickTarget, together, okCount, codes, teardown, leave, joinRoom, must } from '../lib/room.js';
import { makeBots } from '../lib/users.js';
import { backdatePlayers } from '../lib/db.js';
import { isServerFault } from '../lib/metrics.js';

const online = (ctx, roomId) =>
  ctx.db.q('select id, user_id, is_host from public.players where room_id = $1 and is_online is true order by created_at, id', [roomId]);

function botForHost(ctx, bots, rows) {
  const host = rows.find((r) => r.is_host);
  return host ? bots.find((b) => b.userId === host.user_id) : null;
}

export const roomRaces = [
  {
    name: 'race: many joins for the last seat',
    async run(ctx, rng) {
      const s = await readyRoom(ctx, rng, 3, { maxPlayers: 4, prefix: 'ls' });
      const comers = await makeBots(ctx, 6, { prefix: 'seat' });
      try {
        const res = await together(comers.map((b) => () => joinRoom(b, s.room.room_code)));
        ctx.findings.expect(okCount(res) === 1, 'Last seat: not exactly one join succeeded', codes(res));
        ctx.findings.expect(res.every((r) => !r.error || r.code === 'ROOM_FULL'), 'Last seat: unexpected error', codes(res));
      } finally {
        await teardown([...s.bots, ...comers]);
      }
    },
  },
  {
    name: 'race: same name twice',
    async run(ctx, rng) {
      const s = await readyRoom(ctx, rng, 4, { prefix: 'sn' });
      const comers = await makeBots(ctx, 7, { prefix: 'twin' });
      try {
        const names = ['Twin', 'twin', 'TWIN', ' Twin ', 'Twin', 'Twin​', '‮niwT'];
        const res = await together(comers.map((b, i) => () => joinRoom(b, s.room.room_code, names[i])));
        ctx.findings.expect(okCount(res.slice(0, 5)) === 1, 'Same name: not exactly one join succeeded', codes(res));
        ctx.findings.expect(res.slice(0, 5).every((r) => !r.error || r.code === 'USERNAME_TAKEN'), 'Same name: unexpected error', codes(res));
        for (const [i, r] of res.slice(5).entries()) {
          if (!r.error) {
            ctx.findings.warn('Look-alike name accepted (zero-width / RTL override characters)', { name: JSON.stringify(names[5 + i]), stored: r.data.player.username });
          }
        }
      } finally {
        await teardown([...s.bots, ...comers]);
      }
    },
  },
  {
    name: 'race: join while start',
    async run(ctx, rng) {
      const s = await readyRoom(ctx, rng, 4, { prefix: 'jw' });
      const comers = await makeBots(ctx, 3, { prefix: 'jws' });
      try {
        const res = await together([
          () => s.host.rpc('start_game', { p_room_id: s.room.id }),
          ...comers.map((b) => () => joinRoom(b, s.room.room_code)),
        ]);
        const roundId = must(res[0], 'start_game');
        const parts = (await ctx.db.q('select player_id from public.round_participants where round_id = $1', [roundId])).map((r) => r.player_id);
        res.slice(1).forEach((r) => {
          if (r.error) ctx.findings.expect(r.code === 'ROOM_ALREADY_STARTED', 'Join racing start failed oddly', r.code);
          else ctx.findings.expect(parts.includes(r.data.player.id), 'Joined before start but missing from round 1', { player: r.data.player.id, parts });
        });
      } finally {
        await teardown([...s.bots, ...comers]);
      }
    },
  },
  {
    name: 'race: host leaves during a phase change',
    async run(ctx, rng, rep) {
      const s = await readyRoom(ctx, rng, 5, { prefix: 'hl' });
      try {
        const { roundId, truth } = await startRound(ctx, s);
        const inVoting = rep % 2 === 1;
        if (inVoting) {
          await toVoting(s, roundId);
          await Promise.all(s.guests.map((b) => vote(b, roundId, pickTarget(rng, truth.participants, b.playerId))));
        }
        const res = await together([
          () => (inVoting ? s.host.rpc('finalize_voting', { p_round_id: roundId, p_reason: 'host_skip' }) : s.host.rpc('advance_to_voting', { p_round_id: roundId })),
          () => leave(s.host),
          ...s.guests.map((b) => () => b.setPresence(true)),
          ...s.guests.map((b) => () => b.rpc('mark_stale_players_offline', { p_room_id: s.room.id, p_stale_seconds: 90 })),
        ]);
        ctx.findings.expect(res.every((r) => !isServerFault(r)), 'Host leaving during a phase change caused a server error', codes(res));
        const rows = await online(ctx, s.room.id);
        const next = botForHost(ctx, s.bots, rows);
        ctx.findings.expect(!!next && next !== s.host, 'No new host after the host left', rows);
        if (next) {
          await next.rpc('advance_to_voting', { p_round_id: roundId });
          const fin = await next.rpc('finalize_voting', { p_round_id: roundId, p_reason: 'host_skip' });
          ctx.findings.expect(!fin.error, 'New host could not finish the round', fin.code);
        }
      } finally {
        await teardown(s.bots);
      }
    },
  },
  {
    name: 'race: everyone leaves',
    async run(ctx, rng) {
      const s = await readyRoom(ctx, rng, 6, { prefix: 'el' });
      try {
        await startRound(ctx, s);
        const res = await together(s.bots.map((b) => () => leave(b)));
        ctx.findings.expect(res.every((r) => !r.error), 'Leaving failed when everyone left at once', res.map((r) => r.error?.message ?? r.status));
        const room = await ctx.db.one('select status from public.rooms where id = $1', [s.room.id]);
        ctx.findings.expect(room.status === 'finished', 'Room not finished after everyone left', room);
      } finally {
        await teardown(s.bots);
      }
    },
  },
  {
    name: 'race: mark_stale from every member at once',
    async run(ctx, rng, rep) {
      const s = await readyRoom(ctx, rng, 6, { prefix: 'ms' });
      try {
        await startRound(ctx, s);
        const stale = rep % 2 === 0 ? [s.host, s.guests[0]] : [s.guests[0], s.guests[1]];
        await backdatePlayers(ctx.db, stale.map((b) => b.playerId), 200);
        const res = await together(s.bots.map((b) => () => b.rpc('mark_stale_players_offline', { p_room_id: s.room.id, p_stale_seconds: 90 })));
        ctx.findings.expect(res.every((r) => !isServerFault(r)), 'mark_stale storm caused a server error', codes(res));
        const rows = await online(ctx, s.room.id);
        ctx.findings.expect(rows.length === 4, 'mark_stale storm left the wrong players online', { expected: 4, rows });
        const marked = res.filter((r) => !r.error).reduce((a, r) => a + (r.data ?? 0), 0);
        ctx.findings.expect(marked === 2, 'mark_stale storm marked players offline more than once', { marked, codes: codes(res) });
      } finally {
        await teardown(s.bots);
      }
    },
  },
  {
    name: 'race: leave/join loops',
    async run(ctx, rng) {
      const s = await readyRoom(ctx, rng, 4, { maxPlayers: 5, prefix: 'lj' });
      const extra = await makeBots(ctx, 2, { prefix: 'ljx' });
      try {
        for (let i = 0; i < 8; i++) {
          const mover = rng.pick(s.bots);
          const res = await together([
            () => leave(mover),
            () => joinRoom(mover, s.room.room_code),
            () => joinRoom(extra[i % 2], s.room.room_code),
            () => leave(extra[(i + 1) % 2]),
            () => s.bots[0].rpc('mark_stale_players_offline', { p_room_id: s.room.id, p_stale_seconds: 90 }),
          ]);
          ctx.findings.expect(res.every((r) => !isServerFault(r)), 'Leave/join loop caused a server error', codes(res));
        }
      } finally {
        await teardown([...s.bots, ...extra]);
      }
    },
  },
  {
    name: 'race: delete_current_account in the middle of a round',
    async run(ctx, rng, rep) {
      const s = await readyRoom(ctx, rng, 5, { prefix: 'da' });
      try {
        const { roundId, truth } = await startRound(ctx, s);
        ctx.deletedRooms.add(s.room.id);
        const who = [s.guests[0], s.host, s.bots.find((b) => b.playerId === truth.imposter_player_id)][rep % 3];
        const inVoting = rep % 2 === 0;
        if (inVoting) await toVoting(s, roundId);
        const voters = s.bots.filter((b) => b !== who);
        const res = await together([
          () => who.rpc('delete_current_account'),
          ...voters.map((b) => () => (inVoting ? vote(b, roundId, pickTarget(rng, truth.participants, b.playerId)) : b.setPresence(true))),
        ]);
        ctx.findings.expect(!res[0].error, 'delete_current_account failed mid-round', { code: res[0].code, status: res[0].status });
        ctx.findings.expect(res.every((r) => !isServerFault(r)), 'Account deletion mid-round caused a server error', codes(res));
        const rows = await online(ctx, s.room.id);
        const host = botForHost(ctx, s.bots, rows);
        ctx.findings.expect(!!host, 'No host after an account was deleted mid-round', rows);
        if (host) {
          await host.rpc('advance_to_voting', { p_round_id: roundId });
          const fin = await host.rpc('finalize_voting', { p_round_id: roundId, p_reason: 'host_skip' });
          ctx.findings.expect(!fin.error, 'Round could not be finished after an account deletion', fin.code);
          const next = await host.rpc('create_next_round', { p_room_id: s.room.id, p_expected_round_number: 2 });
          ctx.findings.expect(!next.error, 'Next round could not start after an account deletion', next.code);
        }
        s.bots.splice(s.bots.indexOf(who), 1);
      } finally {
        await teardown(s.bots);
      }
    },
  },
];
