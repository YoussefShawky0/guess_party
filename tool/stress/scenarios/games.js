// Part 1: N rooms of real clients playing whole games, in load steps.
import { playRoom } from '../lib/game.js';
import { dbStats } from '../lib/db.js';
import { rngFor } from '../lib/rng.js';
import { freePlanCapacity, realisticGameMinutes } from '../lib/capacity.js';

const LIMIT_RE = /limit|too many|max|rate|exceed|tenant/i;

function callBytes(metrics, labels) {
  let bytes = 0;
  let n = 0;
  for (const l of labels) {
    const c = metrics.calls.get(l);
    if (c) {
      bytes += c.bytes;
      n += c.n;
    }
  }
  return { bytes, n };
}

/** Cup totals equal the games: sync like get_cup does, then count. */
async function checkCups(ctx, label) {
  for (const [cupId, exp] of ctx.expectations.cups) {
    if (exp.checked) continue;
    exp.checked = true;
    await ctx.db.q('select private.sync_cup($1::uuid, clock_timestamp())', [cupId]);
    const row = await ctx.db.one(
      `select (select count(*) from public.cup_games where cup_id = $1)::int as games,
              (select count(*) from public.cup_results r join public.cup_games g on g.id = r.cup_game_id where g.cup_id = $1)::int as results`,
      [cupId],
    );
    ctx.findings.expect(row.games === exp.games, 'Cup games differ from the games played', {
      step: label, cup: cupId, recorded: row.games, expected: exp.games, rooms: exp.rooms, results: row.results,
    }, { scenario: ctx.findings.ownerOf(exp.rooms[0]) });
  }
}

async function runStep(ctx, rooms, stepIndex) {
  const { opts, metrics, findings: f } = ctx;
  const rng = rngFor(opts.seed, `games-step-${stepIndex}`);
  const before = { ...metrics.snapshot(), db: await dbStats(ctx.db), hb: callBytes(metrics, ['PATCH players']).n,
    timeBytes: callBytes(metrics, ['PATCH players', 'rpc mark_stale_players_offline', 'GET rooms']).bytes };
  const started = Date.now();
  const deadlineAt = Math.min(ctx.deadlineAt - 60000, started + opts.minutes * 60000);
  let peak = before.db.connections;
  const sampler = setInterval(async () => {
    try {
      const s = await dbStats(ctx.db);
      peak = Math.max(peak, s.connections);
      metrics.gauge('db_connections', s.connections);
      metrics.gauge('db_active', s.active);
    } catch {
      // sampling is best effort
    }
  }, 5000);
  const sizes = Array.from({ length: rooms }, () => rng.int(opts.minPlayers, opts.maxPlayers));
  const outcomes = await Promise.allSettled(
    sizes.map((size, i) => playRoom(ctx, rng.child(`room-${i}`), { size, deadlineAt, index: `${stepIndex}_${i}` })),
  );
  clearInterval(sampler);
  const elapsedMin = (Date.now() - started) / 60000;
  const after = { ...metrics.snapshot(), db: await dbStats(ctx.db), hb: callBytes(metrics, ['PATCH players']).n,
    timeBytes: callBytes(metrics, ['PATCH players', 'rpc mark_stale_players_offline', 'GET rooms']).bytes };

  let games = 0;
  let rounds = 0;
  let canaryMissing = 0;
  outcomes.forEach((o, i) => {
    if (o.status === 'fulfilled') {
      games += o.value.games;
      rounds += o.value.rounds;
      canaryMissing += o.value.canaryMissing;
    } else {
      const e = o.reason;
      f.fail(`A game room broke: ${e?.step ?? 'error'} ${e?.code ?? ''}`.trim(), {
        step: `${rooms} rooms`, room: i, size: sizes[i], message: String(e?.message ?? e), extra: e?.extra, stack: String(e?.stack ?? '').slice(0, 800),
      }, { key: `game-broke-${e?.step}-${e?.code}` });
    }
  });
  const players = sizes.reduce((a, b) => a + b, 0);
  const avgPlayers = players / rooms;
  const msgs = after.realtime - before.realtime;
  const hbDeliveries = (after.hb - before.hb) * avgPlayers;
  const step = {
    rooms,
    players,
    games,
    rounds,
    minutes: +elapsedMin.toFixed(2),
    msgsPerRoomMinute: msgs / (rooms * elapsedMin),
    heartbeatMsgsPerRoomMinute: hbDeliveries / (rooms * elapsedMin),
    eventMsgsPerGame: games ? Math.max(0, msgs - hbDeliveries) / games : null,
    dbBytesPerGame: games ? (after.db.tableBytes - before.db.tableBytes) / games : null,
    egressPerGame: games ? (after.egress - before.egress + after.rtBytes - before.rtBytes) / games : null,
    timeEgressPerPlayerMinute: (after.timeBytes - before.timeBytes) / (players * elapsedMin),
    peakConnections: peak,
    canaryMissing,
    avgPlayers,
  };
  metrics.stepMarks.push(step);
  await checkCups(ctx, `${rooms} rooms`);
  if (canaryMissing) {
    const limitHit = Object.keys(metrics.channels.failures).some((k) => LIMIT_RE.test(k));
    const evidence = { step: `${rooms} rooms`, canaryMissing, channelFailures: metrics.channels.failures };
    if (limitHit) f.warn(`Realtime limit reached at ${rooms} rooms / ${players} players (leak scan incomplete for ${canaryMissing} clients)`, evidence);
    else f.fail(`Realtime delivered nothing to ${canaryMissing} clients (leak scan would be vacuous)`, evidence, { key: `canary-${rooms}` });
  }
  return step;
}

export async function gamesScenario(ctx) {
  const steps = [];
  for (const [i, rooms] of ctx.opts.steps.entries()) {
    if (Date.now() > ctx.deadlineAt - 90000) {
      ctx.findings.info('Load step skipped: run deadline', { rooms });
      break;
    }
    steps.push(await runStep(ctx, rooms, i));
    await ctx.afterStep(`games: ${rooms} rooms`);
  }
  ctx.results.steps = steps;
  const played = steps.filter((s) => s.games > 0);
  if (!played.length) return 'no games finished';
  const total = (k) => played.reduce((a, s) => a + s[k] * s.games, 0);
  const games = played.reduce((a, s) => a + s.games, 0);
  const avg = (k) => played.reduce((a, s) => a + s[k], 0) / played.length;
  const realGameMinutes = realisticGameMinutes();
  const db = (await ctx.db.one('select pg_database_size(current_database())::bigint as b')).b;
  const capacity = freePlanCapacity({
    avgPlayers: avg('avgPlayers'),
    games,
    eventMessagesPerGame: total('eventMsgsPerGame') / games,
    heartbeatMessagesPerRoomMinute: avg('heartbeatMsgsPerRoomMinute'),
    realGameMinutes,
    dbBytesPerGame: total('dbBytesPerGame') / games,
    dbBytesNow: Number(db),
    eventEgressPerGame: total('egressPerGame') / games,
    timeEgressPerPlayerMinute: avg('timeEgressPerPlayerMinute'),
  });
  capacity.assumptions = { realGameMinutes, note: 'bots compress the action; time-driven traffic (heartbeats, polls) is scaled to a human game' };
  ctx.results.capacity = capacity;
  return `${games} games in ${steps.length} steps`;
}
