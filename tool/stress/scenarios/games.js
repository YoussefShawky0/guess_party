// Part 1: N rooms of real clients playing whole games, in load steps.
import { playRoom, ROOMS_PER_HOST } from '../lib/game.js';
import { summarize } from '../lib/metrics.js';
import { dbStats } from '../lib/db.js';
import { rngFor } from '../lib/rng.js';
import { freePlanCapacity, realisticGameMinutes } from '../lib/capacity.js';

/** A Realtime delay (p95) above this means it cannot keep up with the changes. */
const BEHIND_MS = 10000;

/** The app's default number of rounds. */
const HUMAN_ROUNDS = 5;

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
  const before = { ...metrics.snapshot(), db: await dbStats(ctx.db), hb: metrics.heartbeatEchoes, hbSent: callBytes(metrics, ['PATCH players']).n,
    timeBytes: callBytes(metrics, ['PATCH players', 'rpc mark_stale_players_offline', 'GET rooms']).bytes };
  metrics.rt.stepDelays = [];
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
  // Normal bots must stay well below the server's 30 new rooms per account and hour
  // (20270109000000), or the limit would read as a bug in a long load step.
  const busiest = await ctx.db.one(
    'select host_id, count(*)::int as n from public.rooms where created_at >= $1 group by host_id order by n desc limit 1',
    [new Date(started)],
  );
  f.expect((busiest?.n ?? 0) <= ROOMS_PER_HOST, 'A bot account made more rooms in one load step than the harness allows', { step: `${rooms} rooms`, busiest, allowed: ROOMS_PER_HOST }, { key: `rooms-per-host-${rooms}` });
  const elapsedMin = (Date.now() - started) / 60000;
  const after = { ...metrics.snapshot(), db: await dbStats(ctx.db), hb: metrics.heartbeatEchoes, hbSent: callBytes(metrics, ['PATCH players']).n,
    timeBytes: callBytes(metrics, ['PATCH players', 'rpc mark_stale_players_offline', 'GET rooms']).bytes };

  let games = 0;
  let rounds = 0;
  let canaryMissing = 0;
  let canaryChecked = 0;
  outcomes.forEach((o, i) => {
    if (o.status === 'fulfilled') {
      games += o.value.games;
      rounds += o.value.rounds;
      canaryMissing += o.value.canaryMissing;
      canaryChecked += o.value.canaryChecked;
    } else {
      const e = o.reason;
      f.fail(`A game room broke: ${e?.step ?? 'error'} ${e?.code ?? ''}`.trim(), {
        step: `${rooms} rooms`, room: i, size: sizes[i], message: String(e?.message ?? e), extra: e?.extra, stack: String(e?.stack ?? '').slice(0, 800),
      }, { key: `game-broke-${e?.step}-${e?.code}` });
    }
  });
  const players = sizes.reduce((a, b) => a + b, 0);
  const avgPlayers = players / rooms;
  const delay = summarize(metrics.rt.stepDelays);
  // Bots play a game in seconds. This is how many rooms of people make as many games.
  const humanRooms = Math.round((games / elapsedMin) * realisticGameMinutes());
  const msgs = after.realtime - before.realtime;
  // Measured, not estimated: realtime players UPDATEs that changed only last_seen_at.
  const hbDeliveries = after.hb - before.hb;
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
    canaryChecked,
    heartbeatsSent: after.hbSent - before.hbSent,
    heartbeatEchoes: hbDeliveries,
    realtimeDelayMs: delay,
    humanRooms,
    avgPlayers,
  };
  metrics.stepMarks.push(step);
  await checkCups(ctx, `${rooms} rooms`);
  const at = `${rooms} rooms`;
  f.expect(games > 0, 'Load step finished no game (nothing below measures real play)', { step: at, rooms, players, minutes: step.minutes }, { key: `nogames-${rooms}` });
  f.expect(canaryChecked > 0, 'Load step armed no realtime canary', { step: at }, { key: `nocanary-${rooms}` });
  // Realtime decides who may see a change when it processes it, not when it
  // happened. Once it runs far behind, players have left by then, changes are
  // skipped, and neither check below can be read. That is reported as the
  // capacity limit it is, and only when the measured delay proves it.
  const behind = delay.p95 > BEHIND_MS;
  if (behind) {
    step.behind = true;
    f.warn(`Realtime ran ${Math.round(delay.p95 / 1000)} s behind at ${rooms} bot rooms (as busy as about ${humanRooms} rooms of people)`, {
      step: at, delay, canaryMissing, canaryChecked, heartbeatEchoes: hbDeliveries,
    }, { key: `behind-${rooms}` });
    return step;
  }
  f.expect(hbDeliveries === 0, 'Heartbeats still reach Realtime (players UPDATE with only last_seen_at changed)', {
    step: at, echoes: hbDeliveries, heartbeatsSent: step.heartbeatsSent, delay,
  }, { key: `hb-echo-${rooms}` });
  if (canaryMissing) {
    f.fail(`Realtime delivered nothing to ${canaryMissing} clients (leak scan would be vacuous)`, {
      step: at, canaryMissing, delay, channelFailures: metrics.channels.failures,
    }, { key: `canary-${rooms}` });
  }
  return step;
}

export async function gamesScenario(ctx) {
  const steps = [];
  for (const [i, rooms] of ctx.opts.steps.entries()) {
    if (Date.now() > ctx.deadlineAt - 90000) {
      ctx.findings.incomplete('Load step not run: run deadline', { rooms, plannedSteps: ctx.opts.steps }, { key: `step-skip-${rooms}` });
      break;
    }
    steps.push(await runStep(ctx, rooms, i));
    await ctx.afterStep(`games: ${rooms} rooms`);
  }
  ctx.results.steps = steps;
  const played = steps.filter((s) => s.games > 0);
  if (!played.length) {
    ctx.findings.fail('No game finished in any load step', { steps }, { key: 'no-games' });
    return 'no games finished';
  }
  const allGames = played.reduce((a, s) => a + s.games, 0);
  // A step where Realtime fell behind lost messages, so its games look cheaper
  // than they are. Bots also play fewer rounds than a default human game.
  const healthy = played.filter((s) => !s.behind);
  if (!healthy.length) return `${allGames} games in ${steps.length} steps, no estimate: every step ran behind`;
  const games = healthy.reduce((a, s) => a + s.games, 0);
  const rounds = healthy.reduce((a, s) => a + s.rounds, 0);
  const perHumanGame = (k) => (healthy.reduce((a, s) => a + s[k] * s.games, 0) / rounds) * HUMAN_ROUNDS;
  const avg = (k) => healthy.reduce((a, s) => a + s[k], 0) / healthy.length;
  const realGameMinutes = realisticGameMinutes({ rounds: HUMAN_ROUNDS });
  const db = (await ctx.db.one('select pg_database_size(current_database())::bigint as b')).b;
  const capacity = freePlanCapacity({
    avgPlayers: avg('avgPlayers'),
    games,
    eventMessagesPerGame: perHumanGame('eventMsgsPerGame'),
    heartbeatMessagesPerRoomMinute: avg('heartbeatMsgsPerRoomMinute'),
    realGameMinutes,
    dbBytesPerGame: perHumanGame('dbBytesPerGame'),
    dbBytesNow: Number(db),
    eventEgressPerGame: perHumanGame('egressPerGame'),
    timeEgressPerPlayerMinute: avg('timeEgressPerPlayerMinute'),
  });
  capacity.assumptions = { realGameMinutes, note: 'bots compress the action; time-driven traffic (heartbeats, polls) is scaled to a human game, and messages, rows and bytes are scaled by rounds' };
  ctx.results.capacity = capacity;
  return `${allGames} games in ${steps.length} steps`;
}
