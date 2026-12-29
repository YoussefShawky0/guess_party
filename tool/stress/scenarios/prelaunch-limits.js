// Part 3d: the pre-launch limits of 20270109000000_pre_launch_limits.sql.
// That migration lives on another branch. Until it is in supabase/migrations
// these scenarios are reported as "skipped (not applicable)" with the reason
// (lib/completeness.js), never as passed and never as incomplete.
//   - more than 20 real hint or vote changes per player and round: HTTP 429,
//     SQLSTATE PT429, message TOO_MANY_CHANGES; identical repeated upserts
//     succeed and change nothing (round_revisions stays put)
//   - coming online more than 60 times in 10 minutes: 429; going offline always works
//   - more than 30 new rooms per hour (create_room + create_rematch): 429
//     TOO_MANY_ROOMS; a repeated request id is not counted
//   - a waiting-room host silent for 100 s is not removed by a member calling with 60
import { readyRoom, startRound, toVoting, vote, hint, teardown, together } from '../lib/room.js';
import { makeBots } from '../lib/users.js';
import { backdatePlayers } from '../lib/db.js';
import { LIMITS_MIGRATION, needsMigration } from '../lib/completeness.js';
import { finishedRoom } from './races-social.js';

export const LIMITS = { changes: 20, onlinePer10Min: 60, roomsPerHour: 30, silentHostSeconds: 100 };

/** 429 with the refusal the app maps: PostgREST answers SQLSTATE PT429 as HTTP 429. */
export const isTooMany = (r, message) => r?.status === 429 && r?.error?.code === 'PT429' && (message ? r.error.message === message : true);

const revisionOf = async (ctx, roundId) => (await ctx.db.one('select revision from public.round_revisions where round_id = $1', [roundId]))?.revision ?? null;

/** Changes content or target one at a time until the first refusal (at most [max] tries). */
async function changeUntilRefused(max, change) {
  const answers = [];
  for (let i = 0; i < max; i++) {
    const r = await change(i);
    answers.push(r);
    if (r.error) break;
  }
  return answers;
}

function judgeChanges(f, what, answers, max) {
  const accepted = answers.filter((r) => !r.error).length;
  const last = answers[answers.length - 1];
  // The first write of a row may or may not count as a change: 20 or 21 pass.
  f.expect(accepted >= LIMITS.changes && accepted <= LIMITS.changes + 1, `${what}: ${accepted} changes were accepted (limit ${LIMITS.changes})`, { accepted, tried: answers.length, max }, { key: `limits-${what}-count` });
  f.expect(!!last?.error && isTooMany(last, 'TOO_MANY_CHANGES'), `${what}: the change over the limit was not 429 TOO_MANY_CHANGES`, { status: last?.status, error: last?.error ?? null }, { key: `limits-${what}-refusal` });
  return accepted;
}

async function identicalRepeats(ctx, what, bot, roundId, write) {
  const f = ctx.findings;
  const first = await write();
  f.expect(!first.error, `${what}: the first write failed`, first.error, { key: `limits-${what}-ident-first` });
  const rev = await revisionOf(ctx, roundId);
  const repeats = [];
  for (let i = 0; i < 30; i++) repeats.push(await write());
  f.expect(repeats.every((r) => !r.error), `${what}: an identical repeated write was refused`, repeats.find((r) => r.error)?.error ?? null, { key: `limits-${what}-ident-ok` });
  f.expect((await revisionOf(ctx, roundId)) === rev, `${what}: identical repeated writes changed round_revisions`, { before: rev, after: await revisionOf(ctx, roundId) }, { key: `limits-${what}-ident-rev` });
}

async function changesCheck(ctx, rng) {
  const f = ctx.findings;
  const s = await readyRoom(ctx, rng, 4, { prefix: 'lc' });
  try {
    const { roundId, truth } = await startRound(ctx, s);
    const [a, b, c] = s.bots;
    // hints: distinct content every time
    const hints = await changeUntilRefused(LIMITS.changes + 5, (i) => hint(a, roundId, `change ${i}`));
    judgeChanges(f, 'hint changes', hints, LIMITS.changes + 5);
    const stuck = await hint(a, roundId, 'a brand new hint after the limit');
    f.expect(isTooMany(stuck, 'TOO_MANY_CHANGES'), 'A limited player could still change a hint', { status: stuck.status, error: stuck.error ?? null }, { key: 'limits-hint-stays-limited' });
    const kept = hints.filter((r) => !r.error).length - 1;
    const same = await hint(a, roundId, `change ${kept}`);
    f.expect(!same.error, 'A limited player could not repeat the hint already stored', same.error, { key: 'limits-hint-repeat-stored' });
    const others = await together([() => hint(b, roundId, 'b hint'), () => hint(c, roundId, 'c hint')]);
    f.expect(others.every((r) => !r.error), 'The limit of one player stopped other players', others.map((r) => r.error?.message), { key: 'limits-hint-per-player' });
    await identicalRepeats(ctx, 'identical hint', b, roundId, () => hint(b, roundId, 'b hint'));

    // votes: flip between two targets
    await toVoting(s, roundId);
    const targets = truth.participants.filter((p) => p !== c.playerId).slice(0, 2);
    const votes = await changeUntilRefused(LIMITS.changes + 5, (i) => vote(c, roundId, targets[i % 2]));
    judgeChanges(f, 'vote changes', votes, LIMITS.changes + 5);
    const dVote = await vote(b, roundId, truth.participants.find((p) => p !== b.playerId));
    f.expect(!dVote.error, 'The limit of one player stopped another player voting', dVote.error, { key: 'limits-vote-per-player' });
    await identicalRepeats(ctx, 'identical vote', a, roundId, () => vote(a, roundId, truth.participants.find((p) => p !== a.playerId)));
    return 'hints and votes: limit, per-player scope, identical repeats';
  } finally {
    await teardown(s.bots);
  }
}

async function onlineCheck(ctx, rng) {
  const f = ctx.findings;
  const s = await readyRoom(ctx, rng, 3, { prefix: 'lo' });
  try {
    const guest = s.guests[0];
    let ok = 0;
    let refused = null;
    const offline = [];
    for (let i = 0; i < LIMITS.onlinePer10Min + 10 && !refused; i++) {
      offline.push(await guest.setPresence(false));
      const on = await guest.setPresence(true);
      if (on.error) refused = { index: i, ...on };
      else ok += 1;
    }
    f.expect(offline.every((r) => !r.error), 'Going offline was refused while the account was limited', offline.find((r) => r.error)?.error ?? null, { key: 'limits-offline-always' });
    f.expect(!!refused && refused.status === 429 && refused.error?.code === 'PT429', 'Coming online more than 60 times in 10 minutes was not 429', { ok, refused: refused && { status: refused.status, error: refused.error } }, { key: 'limits-online-refusal' });
    // The join counts or does not; 60 in total is the limit either way.
    f.expect(ok >= LIMITS.onlinePer10Min - 2 && ok <= LIMITS.onlinePer10Min, `${ok} online transitions were accepted before the 429 (limit ${LIMITS.onlinePer10Min})`, { ok }, { key: 'limits-online-count' });
    const down = await guest.setPresence(false);
    f.expect(!down.error, 'A limited account could not go offline', down.error, { key: 'limits-offline-after' });
    const hostToggle = await s.host.setPresence(false);
    const hostBack = await s.host.setPresence(true);
    f.expect(!hostToggle.error && !hostBack.error, 'The limit of one account stopped another account', { off: hostToggle.error, on: hostBack.error }, { key: 'limits-online-per-account' });
    return `${ok} online transitions accepted, then 429`;
  } finally {
    await teardown(s.bots);
  }
}

async function roomsCheck(ctx, rng) {
  const f = ctx.findings;
  const s = await finishedRoom(ctx, rng, 4); // the host has made 1 room
  const [other] = await makeBots(ctx, 1, { prefix: 'ln' });
  const host = s.host;
  const roomIds = [s.room.id];
  const params = (id) => ({ p_request_id: id, p_category: s.room.category, p_max_rounds: 1, p_max_players: 4, p_round_duration: 60, p_host_username: host.name, p_local_names: [], p_avatar_id: null, p_local_avatar_ids: [] });
  const newRoom = (i) => (i % 2 === 0
    ? host.rpc('create_room', { ...params(rng.uuid()), p_game_mode: 'online' })
    : host.rpc('create_rematch', { ...params(rng.uuid()), p_previous_room_id: s.room.id }));
  const requests = [];
  try {
    let made = 1;
    let refused = null;
    for (let i = 0; i < LIMITS.roomsPerHour + 5 && !refused; i++) {
      const r = await newRoom(i);
      if (r.error) refused = { i, r };
      else {
        made += 1;
        roomIds.push(r.data.room.id);
        requests.push(r.data.room.id);
        ctx.findings.ownRoom(r.data.room.id);
      }
    }
    f.expect(made === LIMITS.roomsPerHour, `${made} rooms were made before the refusal (limit ${LIMITS.roomsPerHour} an hour)`, { made }, { key: 'limits-rooms-count' });
    f.expect(!!refused && isTooMany(refused.r, 'TOO_MANY_ROOMS'), 'The 31st new room was not 429 TOO_MANY_ROOMS', refused && { status: refused.r.status, error: refused.r.error }, { key: 'limits-rooms-refusal' });
    const viaRematch = await host.rpc('create_rematch', { ...params(rng.uuid()), p_previous_room_id: s.room.id });
    const viaCreate = await host.rpc('create_room', { ...params(rng.uuid()), p_game_mode: 'online' });
    f.expect(isTooMany(viaRematch, 'TOO_MANY_ROOMS') && isTooMany(viaCreate, 'TOO_MANY_ROOMS'), 'create_room and create_rematch do not share one limit', { rematch: viaRematch.error, create: viaCreate.error }, { key: 'limits-rooms-shared' });
    // The same request id is an answer to an old request, not a new room.
    const repeat = await host.rpc('create_room', { ...params(requests[0]), p_game_mode: 'online' });
    f.expect(!repeat.error && repeat.data?.room?.id === requests[0], 'A repeated request id was refused or counted while limited', { status: repeat.status, error: repeat.error }, { key: 'limits-rooms-same-request' });
    const free = await other.rpc('create_room', { ...params(rng.uuid()), p_game_mode: 'online', p_host_username: other.name });
    f.expect(!free.error, 'The room limit of one account stopped another account', free.error, { key: 'limits-rooms-per-account' });
    if (!free.error) {
      other.enterRoom(free.data.room.id, free.data.players?.[0]?.id ?? null);
      roomIds.push(free.data.room.id);
    }
    return `${made} rooms accepted, then 429`;
  } finally {
    // Leave every waiting room the way the app does (own presence rows, one request).
    await host.from('players').update({ is_online: false, last_seen_at: new Date().toISOString() }).in('room_id', roomIds).eq('user_id', host.userId);
    await other.setPresence(false);
    await teardown([...s.bots, other]);
  }
}

async function silentHostCheck(ctx, rng) {
  const f = ctx.findings;
  const s = await readyRoom(ctx, rng, 3, { prefix: 'lh' });
  try {
    await backdatePlayers(ctx.db, [s.host.playerId], LIMITS.silentHostSeconds);
    const r = await s.guests[0].rpc('mark_stale_players_offline', { p_room_id: s.room.id, p_stale_seconds: 60 });
    const host = await ctx.db.one('select is_online from public.players where id = $1', [s.host.playerId]);
    f.expect(!r.error && r.data === 0 && host?.is_online === true, 'A waiting-room host silent for 100 s was removed by a member calling with 60', { answer: r.error ?? r.data, hostOnline: host?.is_online }, { key: 'limits-silent-host' });
    return 'host silent 100 s stays';
  } finally {
    await teardown(s.bots);
  }
}

const needs = (run) => needsMigration(LIMITS_MIGRATION, run);

export const preLaunchLimits = [
  { name: 'limits: 20 hint or vote changes per player and round', reps: 1, run: needs(changesCheck) },
  { name: 'limits: 60 online transitions in 10 minutes', reps: 1, run: needs(onlineCheck) },
  { name: 'limits: 30 new rooms per hour', reps: 1, run: needs(roomsCheck) },
  { name: 'limits: silent waiting-room host', reps: 1, run: needs(silentHostCheck) },
];
