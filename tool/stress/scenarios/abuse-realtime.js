// Part 3c: listening where one must not. A stranger and a member of another
// room subscribe to every published table (unfiltered and filtered on the
// victim room) and to the app's own channel topics while the victim room
// plays a round. Every payload goes through the scanner (leaks.js); each
// attacker must first receive a canary on its own room, or the scan counts
// as vacuous and fails. Also: many channels, broadcast spam, code guessing.
import { readyRoom, startRound, toVoting, vote, hint, chat, pickTarget, teardown, must, sleep, joinRoom } from '../lib/room.js';
import { makeBots } from '../lib/users.js';
import { Screens } from '../lib/app.js';
import { votesOf } from '../lib/db.js';
import { playerArrived } from '../lib/bot.js';
import { ROOM_CODE, CODE_LIMIT, guessEstimate, guessOutcome, limitedGuessRate } from '../lib/capacity.js';

// 20261229000000 dropped these from supabase_realtime (round_revisions is the signal).
export const UNPUBLISHED = ['characters', 'hints', 'rounds', 'votes'];

export async function publishedTables(db) {
  const rows = await db.q(`select tablename from pg_catalog.pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' order by 1`);
  return rows.map((r) => r.tablename);
}

/** Only published tables: one binding on an unpublished table can fail the whole channel. */
async function listenEverywhere(attacker, victimRoom, roundId, published) {
  const has = (t) => published.includes(t);
  const subs = [attacker.subscribe(`all_tables_${attacker.name}`, published.map((table) => ({ table })))];
  for (const table of ['players', 'messages', 'round_revisions', 'room_invites'].filter(has)) {
    subs.push(attacker.subscribe(`${table}_victim_${attacker.name}`, [{ table, filter: `room_id=eq.${victimRoom}` }]));
  }
  if (has('rooms')) subs.push(attacker.subscribe(`room_details_${victimRoom}`, [{ table: 'rooms', filter: `id=eq.${victimRoom}` }]));
  if (has('messages')) subs.push(attacker.subscribe(`chat_messages_${roundId}`, [{ table: 'messages', filter: `round_id=eq.${roundId}` }]));
  for (const table of ['round_revisions', 'votes', 'hints'].filter(has)) {
    subs.push(attacker.subscribe(`${table}_round_${attacker.name}`, [{ table, filter: `round_id=eq.${roundId}` }]));
  }
  if (has('rounds')) subs.push(attacker.subscribe(`rounds_round_${attacker.name}`, [{ table: 'rounds', filter: `id=eq.${roundId}` }]));
  return Promise.all(subs);
}

async function manyChannels(ctx, bot, n) {
  const results = [];
  const timeoutMs = ctx.opts.profile === 'pr' ? 8000 : 20000;
  for (let i = 0; i < n; i++) results.push(bot.subscribe(`flood_${i}`, [{ table: 'players', filter: `room_id=eq.${bot.roomId}` }], { timeoutMs }));
  const all = await Promise.all(results);
  const ok = all.filter((r) => r.ok).length;
  const reasons = {};
  for (const r of all.filter((x) => !x.ok)) reasons[r.reason] = (reasons[r.reason] ?? 0) + 1;
  for (const r of all) await bot.removeChannel(r.channel);
  return { requested: n, subscribed: ok, failed: n - ok, reasons };
}

async function broadcastSpam(ctx, attacker, listener, topic, n) {
  await listener.subscribe(topic, [], { broadcast: true });
  const { channel, ok } = await attacker.subscribe(topic, [], { broadcast: true });
  if (!ok) return { joined: false };
  const sent = {};
  for (let i = 0; i < n; i++) {
    const r = await channel.send({ type: 'broadcast', event: 'spam', payload: { i } });
    sent[r] = (sent[r] ?? 0) + 1;
  }
  await sleep(1500);
  return { joined: true, sent, receivedByRoomMember: listener.broadcastsReceived ?? 0 };
}

const liveCodes = (db) =>
  db.one(`select count(*)::int as existing, (count(*) filter (where status = 'waiting'))::int as waiting
          from public.rooms where game_mode = 'online'`);

/**
 * One client, 8 requests in flight, never repeating a code: k-th guess is
 * first + (offset + k * 104729) mod 900000 (104729 is coprime with 900000).
 */
async function guessCodes(ctx, rng, bot, ms) {
  const t0 = Date.now();
  const end = t0 + ms;
  const offset = rng.int(0, ROOM_CODE.size - 1);
  let k = 0;
  const outcome = {};
  const samples = [await liveCodes(ctx.db)];
  const sampler = setInterval(() => liveCodes(ctx.db).then((s) => samples.push(s), () => {}), 2000);
  const worker = async () => {
    while (Date.now() < end) {
      const code = String(ROOM_CODE.first + ((offset + k++ * 104729) % ROOM_CODE.size));
      const r = await bot.rpc('join_room', { p_room_code: code, p_username: 'Guesser', p_avatar_id: null });
      const kind = r.error ? r.code : 'JOINED';
      outcome[kind] = (outcome[kind] ?? 0) + 1;
      if (!r.error) {
        ctx.findings.ownRoom(r.data.room.id);
        await bot.from('players').update({ is_online: false }).eq('id', r.data.player.id);
      }
    }
  };
  await Promise.all(Array.from({ length: 8 }, () => worker()));
  clearInterval(sampler);
  samples.push(await liveCodes(ctx.db));
  const mean = (key) => samples.reduce((a, s) => a + s[key], 0) / samples.length;
  const seconds = (Date.now() - t0) / 1000;
  const o = guessOutcome(outcome);
  ctx.findings.expect(o.misses <= CODE_LIMIT.misses, 'Wrong-code limit did not hold for one account', outcome);
  // Refused calls test no code, and over a long run one account gets at most
  // the limit's rate, so the estimate uses the smaller of the two.
  const rate = Math.min(o.answered / seconds, limitedGuessRate());
  return {
    codeSpace: { ...ROOM_CODE },
    guesses: k,
    seconds: +seconds.toFixed(1),
    outcomes: outcome,
    roomsFound: o.found,
    refusedByLimit: o.limited,
    hitRateMeasured: o.answered ? o.found / o.answered : null,
    hitRateExpected: +(mean('existing') / ROOM_CODE.size).toExponential(2),
    ...guessEstimate({ rate, existing: Math.round(mean('existing')), waiting: Math.round(mean('waiting')) }),
    note: `one signed-in client with 8 requests in flight; ROOM_NOT_FOUND is a refusal (PostgREST sends it as HTTP 500); ` +
      `after ${CODE_LIMIT.misses} misses in ${CODE_LIMIT.windowSeconds / 60} min every call is TOO_MANY_ATTEMPTS (HTTP 429)`,
  };
}

export async function abuseRealtime(ctx, rng) {
  const f = ctx.findings;
  const victim = await readyRoom(ctx, rng, 4, { prefix: 'tv' });
  const other = await readyRoom(ctx, rng, 4, { prefix: 'to' });
  const [stranger, guesser, ...helpers] = await makeBots(ctx, 4, { prefix: 'tx' });
  // The listening stranger is alone in its own waiting room, so it has a canary.
  const strangerRoom = await readyRoom(ctx, rng, 1, { prefix: 'ts' });
  const all = [...victim.bots, ...other.bots, stranger, guesser, ...helpers, ...strangerRoom.bots];
  try {
    const lone = strangerRoom.host;
    const published = await publishedTables(ctx.db);
    const stillPublished = UNPUBLISHED.filter((t) => published.includes(t));
    f.expect(stillPublished.length === 0, 'Tables no app listens to are still in supabase_realtime', { stillPublished, published });
    ctx.results.numbers.publishedTables = published;
    const screens = victim.bots.map((b) => new Screens(b));
    await Promise.all(screens.map((s) => s.openGame(victim.room.id)));
    const { roundId, truth } = await startRound(ctx, victim);
    await Promise.all(screens.map((s) => s.openRound(victim.room.id, roundId)));
    const attackers = [lone, other.host];
    const subs = await Promise.all(attackers.map((a) => listenEverywhere(a, victim.room.id, roundId, published)));
    // Canary: someone joins each attacker's own waiting room; the attacker must
    // get that players INSERT. (A heartbeat no longer produces any event.)
    for (const [i, a] of attackers.entries()) {
      const own = await a.subscribe(`canary_${a.name}`, [{ table: 'players', filter: `room_id=eq.${a.roomId}` }]);
      const wait = a.canary(playerArrived(a.roomId, helpers[i].userId), 15000);
      const code = a === lone ? strangerRoom.room.room_code : other.room.room_code;
      const joined = await joinRoom(helpers[i], code);
      const got = await wait;
      f.expect(own.ok && !joined.error && got, 'Attacker canary missing: realtime scan of the attacker would be vacuous', {
        attacker: a.name, own: own.reason ?? 'ok', join: joined.code ?? 'ok', subs: subs[i].map((s) => s.reason ?? 'ok'),
      });
    }
    const before = { lone: lone.received, other: other.host.received };
    // Victim plays a round.
    await Promise.all(victim.bots.map((b) => hint(b, roundId, rng.token('hint'))));
    await Promise.all(victim.bots.map((b) => chat(b, victim.room.id, roundId, rng.token('msg'))));
    await toVoting(victim, roundId);
    await Promise.all(victim.bots.map((b) => vote(b, roundId, pickTarget(rng, truth.participants, b.playerId))));
    await sleep(1500);
    must(await victim.host.rpc('finalize_voting', { p_round_id: roundId, p_reason: 'all_votes' }), 'finalize');
    ctx.voteSnapshots.set(roundId, await votesOf(ctx.db, roundId));
    await sleep(2500);
    ctx.results.numbers.attackerPayloads = { stranger: lone.received - before.lone, otherRoomMember: other.host.received - before.other };
    ctx.results.numbers.manyChannels = await manyChannels(ctx, lone, 150);
    const spam = await broadcastSpam(ctx, stranger, victim.guests[0], `room_details_${victim.room.id}`, 100);
    ctx.results.numbers.broadcastSpam = spam;
    if (spam.receivedByRoomMember > 0) {
      f.warn("A stranger can push broadcast messages into a room's channel topic (counts against the message quota)", spam);
    }
    ctx.results.numbers.codeGuessing = await guessCodes(ctx, rng, guesser, 8000);
    await Promise.all(screens.map((s) => s.closeAll()));
    return 'listened on every table and topic';
  } finally {
    await teardown(all);
  }
}
