// HTTP-only building blocks shared by games, races and abuse scenarios.
import { makeBots } from './users.js';
import { roundTruth } from './db.js';
import { createdRoom, joinedRoom, roundId as shapeRoundId } from './shapes.js';

export class StepError extends Error {
  constructor(step, res, extra = {}) {
    super(`${step} failed: ${res?.status ?? ''} ${res?.code ?? res?.error?.message ?? ''}`.trim());
    this.step = step;
    this.status = res?.status;
    this.code = res?.code;
    this.extra = extra;
  }
}

export function must(res, step, extra) {
  if (res?.error) throw new StepError(step, res, extra);
  return res.data;
}

export const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

/** Starts all thunks at the same instant (one microtask turn). */
export async function together(thunks) {
  let release;
  const gate = new Promise((r) => (release = r));
  const runs = thunks.map(async (fn) => {
    await gate;
    return fn();
  });
  release();
  return Promise.allSettled(runs).then((all) =>
    all.map((s) => (s.status === 'fulfilled' ? s.value : { error: s.reason, code: String(s.reason?.message ?? s.reason) })),
  );
}

export function avatar(rng) {
  return `a${String(rng.int(1, 12)).padStart(2, '0')}`;
}

export function roomParams(rng, ctx, host, over = {}) {
  return {
    p_request_id: rng.uuid(),
    p_category: over.category ?? rng.pick(ctx.categories).key,
    p_max_rounds: over.maxRounds ?? 3,
    p_max_players: over.maxPlayers ?? 10,
    p_round_duration: over.duration ?? 60,
    p_game_mode: 'online',
    p_host_username: host.name,
    p_local_names: [],
    p_avatar_id: avatar(rng),
    p_local_avatar_ids: [],
  };
}

export async function createRoom(ctx, host, rng, over = {}) {
  const params = roomParams(rng, ctx, host, over);
  const { room, hostPlayer } = createdRoom(must(await host.rpc('create_room', params), 'create_room'));
  host.enterRoom(room.id, hostPlayer.id);
  return { room, params, hostPlayer };
}

export async function joinRoom(bot, code, name = bot.name, avatarId = 'a01') {
  const res = await bot.rpc('join_room', { p_room_code: code, p_username: name, p_avatar_id: avatarId });
  if (!res.error) {
    const { room, player } = joinedRoom(res.data);
    bot.enterRoom(room.id, player.id);
  }
  return res;
}

/** n signed-in users in one waiting room; bots[0] is the host. */
export async function readyRoom(ctx, rng, n, over = {}) {
  const bots = await makeBots(ctx, n, { prefix: over.prefix ?? 'r' });
  const [host, ...guests] = bots;
  const { room, params } = await createRoom(ctx, host, rng, over);
  for (const g of guests) must(await joinRoom(g, room.room_code), 'join_room', { room: room.id });
  return { bots, host, guests, room, params };
}

export async function startRound(ctx, setup) {
  const roundId = shapeRoundId(must(await setup.host.rpc('start_game', { p_room_id: setup.room.id }), 'start_game'), 'start_game');
  for (const b of setup.bots) b.enterRound(roundId);
  const truth = await roundTruth(ctx.db, roundId);
  ctx.truth.set(roundId, truth);
  return { roundId, truth };
}

export async function toVoting(setup, roundId) {
  return must(await setup.host.rpc('advance_to_voting', { p_round_id: roundId }), 'advance_to_voting');
}

export function vote(bot, roundId, target) {
  return bot.from('votes').upsert(
    { round_id: roundId, voter_player_id: bot.playerId, voted_player_id: target },
    { onConflict: 'round_id,voter_player_id' },
  );
}

export function hint(bot, roundId, content) {
  return bot.from('hints').upsert(
    { round_id: roundId, player_id: bot.playerId, content },
    { onConflict: 'round_id,player_id' },
  );
}

export function chat(bot, roomId, roundId, content, extra = {}) {
  return bot.rpc('send_chat_message', { p_room_id: roomId, p_round_id: roundId, p_content: content, ...extra });
}

/** Votes for a random other participant (bots cannot know the imposter). */
export function pickTarget(rng, participants, self) {
  return rng.pick(participants.filter((p) => p !== self));
}

export function leave(bot) {
  return bot.setPresence(false);
}

/** Everyone leaves and every client closes. Never throws. */
export async function teardown(bots) {
  await Promise.allSettled(bots.map((b) => b.setPresence(false)));
  await Promise.allSettled(bots.map((b) => b.close()));
}

export const okCount = (results) => results.filter((r) => r && !r.error).length;
export const codes = (results) => results.map((r) => (r?.error ? r.code ?? r.error?.message ?? 'error' : 'ok'));
