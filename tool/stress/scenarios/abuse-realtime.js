// Part 3c: listening where one must not. A stranger and a member of another
// room subscribe to every published table (unfiltered and filtered on the
// victim room) and to the app's own channel topics while the victim room
// plays a round. Every payload goes through the scanner (leaks.js); each
// attacker must first receive a canary on its own room, or the scan counts
// as vacuous and fails. Also: many channels, broadcast spam, code guessing.
import { readyRoom, startRound, toVoting, vote, hint, chat, pickTarget, teardown, must, sleep } from '../lib/room.js';
import { makeBots } from '../lib/users.js';
import { Screens } from '../lib/app.js';
import { votesOf } from '../lib/db.js';

const PUBLISHED = ['characters', 'hints', 'messages', 'players', 'rooms', 'round_revisions', 'rounds', 'votes', 'room_invites', 'friend_room_invites'];

async function listenEverywhere(attacker, victimRoom, roundId) {
  const subs = [attacker.subscribe(`all_tables_${attacker.name}`, PUBLISHED.map((table) => ({ table })))];
  for (const table of ['players', 'messages', 'round_revisions', 'room_invites']) {
    subs.push(attacker.subscribe(`${table}_victim_${attacker.name}`, [{ table, filter: `room_id=eq.${victimRoom}` }]));
  }
  subs.push(attacker.subscribe(`room_details_${victimRoom}`, [{ table: 'rooms', filter: `id=eq.${victimRoom}` }]));
  subs.push(attacker.subscribe(`chat_messages_${roundId}`, [{ table: 'messages', filter: `round_id=eq.${roundId}` }]));
  for (const table of ['votes', 'hints', 'rounds']) {
    subs.push(attacker.subscribe(`${table}_round_${attacker.name}`, [{ table, filter: `${table === 'rounds' ? 'id' : 'round_id'}=eq.${roundId}` }]));
  }
  return Promise.all(subs);
}

async function manyChannels(ctx, bot, n) {
  const results = [];
  for (let i = 0; i < n; i++) results.push(bot.subscribe(`flood_${i}`, [{ table: 'players', filter: `room_id=eq.${bot.roomId}` }]));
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

async function guessCodes(ctx, bot, ms) {
  const end = Date.now() + ms;
  let tries = 0;
  let hits = 0;
  const worker = async (w) => {
    let i = 0;
    while (Date.now() < end) {
      const code = String(100000 + ((w * 7919 + i++ * 104729 + tries) % 900000));
      const r = await bot.rpc('join_room', { p_room_code: code, p_username: 'Guesser', p_avatar_id: null });
      tries += 1;
      if (r.code !== 'ROOM_NOT_FOUND') {
        hits += 1;
        if (!r.error) await bot.from('players').update({ is_online: false }).eq('id', r.data.player.id);
        if (!r.error) ctx.findings.ownRoom(r.data.room.id);
      }
    }
  };
  await Promise.all(Array.from({ length: 8 }, (_, w) => worker(w)));
  const waiting = (await ctx.db.one(`select count(*)::int as n from public.rooms where status = 'waiting' and game_mode = 'online'`)).n;
  const perSecond = tries / (ms / 1000);
  return {
    triesPerSecond: +perSecond.toFixed(1),
    roomsFound: hits,
    waitingRoomsNow: waiting,
    secondsToFindAWaitingRoomPer100Rooms: +(900000 / (100 * perSecond)).toFixed(1),
    note: 'one signed-in client, 8 parallel requests, no server rate limit on join_room',
  };
}

export async function abuseRealtime(ctx, rng) {
  const f = ctx.findings;
  const victim = await readyRoom(ctx, rng, 4, { prefix: 'tv' });
  const other = await readyRoom(ctx, rng, 4, { prefix: 'to' });
  const [stranger, guesser] = await makeBots(ctx, 2, { prefix: 'tx' });
  // The listening stranger is alone in its own waiting room, so it has a canary.
  const strangerRoom = await readyRoom(ctx, rng, 1, { prefix: 'ts' });
  const all = [...victim.bots, ...other.bots, stranger, guesser, ...strangerRoom.bots];
  try {
    const lone = strangerRoom.host;
    const screens = victim.bots.map((b) => new Screens(b));
    await Promise.all(screens.map((s) => s.openGame(victim.room.id)));
    const { roundId, truth } = await startRound(ctx, victim);
    await Promise.all(screens.map((s) => s.openRound(victim.room.id, roundId)));
    const attackers = [lone, other.host];
    const subs = await Promise.all(attackers.map((a) => listenEverywhere(a, victim.room.id, roundId)));
    // Canary: each attacker must see its own room's presence row.
    for (const a of attackers) {
      const own = await a.subscribe(`canary_${a.name}`, [{ table: 'players', filter: `room_id=eq.${a.roomId}` }]);
      const wait = a.canary(15000);
      await a.setPresence(true);
      const got = await wait;
      f.expect(own.ok && got, 'Attacker canary missing: realtime scan of the attacker would be vacuous', { attacker: a.name, own: own.reason, subs: subs.flat().map((s) => s.reason ?? 'ok') });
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
    ctx.results.numbers.codeGuessing = await guessCodes(ctx, guesser, 8000);
    await Promise.all(screens.map((s) => s.closeAll()));
    return 'listened on every table and topic';
  } finally {
    await teardown(all);
  }
}
