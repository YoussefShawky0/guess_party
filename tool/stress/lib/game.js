// One room playing whole games the way the app does, until its deadline.
import { makeBots } from './users.js';
import { Screens, roundSnapshot } from './app.js';
import { votesOf, scoresOf, roundTruth } from './db.js';
import { createRoom, joinRoom, must, sleep, hint, chat, vote, pickTarget, avatar, together, teardown, StepError } from './room.js';
import { roomUpdated, playerArrived } from './bot.js';
import * as shape from './shapes.js';

const sameSet = (a, b) => a.length === b.length && [...a].sort().join() === [...b].sort().join();

/** Redaction of the secure round RPC, per player. */
function checkRedaction(ctx, bot, snap, truth) {
  const f = ctx.findings;
  const row = snap.row;
  if (!f.expect(!!row, 'get_round_for_player_v2 returned no row to a participant', { player: bot.playerId, round: truth.id })) return;
  const isImposter = bot.playerId === truth.imposter_player_id;
  if (truth.phase !== 'results' && row.phase !== 'results') {
    f.expect(
      isImposter ? row.character_id === null : row.character_id === truth.character_id,
      isImposter ? 'Word sent to the imposter by get_round_for_player_v2' : 'Word missing for a non-imposter',
      { round: truth.id, player: bot.playerId, got: row.character_id },
    );
    f.expect(
      isImposter ? row.imposter_player_id === bot.playerId : row.imposter_player_id === null,
      'Imposter identity wrong in get_round_for_player_v2 before results',
      { round: truth.id, player: bot.playerId, got: row.imposter_player_id },
    );
    const others = Object.keys(snap.voteState?.votes ?? {}).filter((v) => v !== bot.playerId);
    f.expect(others.length === 0, "get_vote_state showed other players' votes before results", { round: truth.id, others });
  }
  f.expect(sameSet(row.participant_ids ?? [], truth.participants), 'participant_ids differ from round_participants', {
    round: truth.id,
    got: row.participant_ids,
    truth: truth.participants,
  });
}

async function playRound(ctx, rng, g, roundId, number) {
  const { bots, host, room, screens } = g;
  const f = ctx.findings;
  const truth = await roundTruth(ctx.db, roundId);
  ctx.truth.set(roundId, truth);
  const players = bots.filter((b) => truth.participants.includes(b.playerId));
  await Promise.all(screens.map((s) => s.openRound(room.id, roundId)));
  const snaps = await Promise.all(players.map((b) => roundSnapshot(b, roundId)));
  players.forEach((b, i) => checkRedaction(ctx, b, snaps[i], truth));

  // Hints and chat (ASCII tokens: a bot never types the word).
  await Promise.all(players.map((b) => hint(b, roundId, rng.token('hint'))));
  await Promise.all(players.map((b) => chat(b, room.id, roundId, rng.token('msg'))));
  if (players.length >= 2) {
    const [a, b] = rng.shuffle(players);
    const q = await chat(a, room.id, roundId, `${rng.token('q')}?`, { p_asked_player_id: b.playerId });
    if (!q.error) await chat(b, room.id, roundId, rng.token('ans'), { p_reply_to_id: shape.chatSent(q.data).id });
  }
  await sleep(rng.int(800, 2000));

  must(await host.rpc('advance_to_voting', { p_round_id: roundId }), 'advance_to_voting', { round: roundId });
  const voteResults = await Promise.all(players.map((b) => vote(b, roundId, pickTarget(rng, truth.participants, b.playerId))));
  const votedOk = voteResults.filter((r) => !r.error).length;
  f.expect(votedOk === players.length, 'A valid vote was refused', { round: roundId, errors: voteResults.map((r) => r.error?.message) });
  // HTTP retry of one vote: still one row for that voter.
  await vote(players[0], roundId, pickTarget(rng, truth.participants, players[0].playerId));

  let finalize = null;
  for (let i = 0; i < 20 && !finalize; i++) {
    const st = await host.rpc('get_vote_state', { p_round_id: roundId });
    if (!st.error && shape.voteState(st.data).all_required_submitted) finalize = await host.rpc('finalize_voting', { p_round_id: roundId, p_reason: 'all_votes' });
    else await sleep(250);
  }
  finalize ??= await host.rpc('finalize_voting', { p_round_id: roundId, p_reason: 'host_skip' });
  shape.finalizeResult(must(finalize, 'finalize_voting', { round: roundId }));
  ctx.voteSnapshots.set(roundId, await votesOf(ctx.db, roundId));
  const dbScores = await scoresOf(ctx.db, room.id);
  const mismatched = Object.entries(finalize.data.scores).filter(([pid, s]) => dbScores[pid] !== s);
  f.expect(mismatched.length === 0, 'finalize_voting returned scores that differ from the database', { round: roundId, mismatched });
  const again = await host.rpc('finalize_voting', { p_round_id: roundId, p_reason: 'host_skip' });
  f.expect(
    again.data?.already_finalized === true && JSON.stringify(again.data.scores) === JSON.stringify(finalize.data.scores),
    'Retried finalize_voting changed something',
    { round: roundId, first: finalize.data, retry: again.data ?? again.code },
  );
  await Promise.all(players.map((b) => roundSnapshot(b, roundId)));
  g.qualifyingRounds += votedOk >= 3 ? 1 : 0;
  g.rounds += 1;
  await sleep(rng.int(300, 900));

  if (number < room.max_rounds) {
    const [n1, n2] = await together([
      () => host.rpc('create_next_round', { p_room_id: room.id, p_expected_round_number: number + 1 }),
      () => host.rpc('create_next_round', { p_room_id: room.id, p_expected_round_number: number + 1 }),
    ]);
    const next = shape.roundId(must(n1, 'create_next_round', { room: room.id }), 'create_next_round');
    f.expect(n2.data === next, 'Retried create_next_round returned a different round', { first: next, retry: n2.data ?? n2.code });
    return next;
  }
  must(await host.rpc('finish_game', { p_room_id: room.id }), 'finish_game');
  must(await host.rpc('finish_game', { p_room_id: room.id }), 'finish_game (retry)');
  return null;
}

/** Lobby: create or rematch, joins, friend invite, cup choice, canaries. */
async function openRoom(ctx, rng, g, previousRoomId) {
  const { bots, host } = g;
  const f = ctx.findings;
  const over = { maxRounds: g.rounds_per_game, maxPlayers: Math.max(4, bots.length) };
  let room;
  if (!previousRoomId) {
    const created = await createRoom(ctx, host, rng, over);
    room = created.room;
    const retry = await host.rpc('create_room', created.params);
    f.expect(retry.data?.room?.id === room.id, 'Retried create_room made a different room', { room: room.id, retry: retry.data?.room?.id ?? retry.code });
  } else {
    const params = { p_previous_room_id: previousRoomId, p_request_id: rng.uuid(), p_category: rng.pick(ctx.categories).key,
      p_max_rounds: over.maxRounds, p_max_players: over.maxPlayers, p_round_duration: 60, p_host_username: host.name,
      p_local_names: [], p_avatar_id: avatar(rng), p_local_avatar_ids: [] };
    const [a, b] = await together([() => host.rpc('create_rematch', params), () => host.rpc('create_rematch', params)]);
    const data = shape.createdRoom(must(a, 'create_rematch'));
    f.expect(b.data?.room?.id === data.room.id, 'Retried create_rematch made a different room', { first: data.room.id, retry: b.data?.room?.id ?? b.code });
    room = data.room;
    host.enterRoom(room.id, data.hostPlayer.id);
  }
  g.room = room;
  await g.screens[0].openLobby(room.id);
  // Canary: the host's lobby players stream must deliver every join.
  const canaries = [];
  host.startHeartbeat();
  for (const [i, b] of bots.slice(1).entries()) {
    canaries.push(host.canary(playerArrived(room.id, b.userId), 20000));
    let res;
    if (previousRoomId) res = await b.rpc('respond_rematch_invite', { p_room_id: room.id, p_accept: true });
    else if (g.friend === b) res = await acceptFriendInvite(ctx, g, b, room);
    else res = await joinRoom(b, room.room_code, b.name, avatar(rng));
    if (i === 0) {
      b.markRejoin(res.data?.player?.id);
      const dup = previousRoomId ? await b.rpc('respond_rematch_invite', { p_room_id: room.id, p_accept: true }) : await joinRoom(b, room.room_code, b.name);
      f.expect(!dup.error && dup.data?.player?.id === res.data?.player?.id, 'Retried join made a second player', { first: res.data?.player?.id, retry: dup.data?.player?.id ?? dup.code });
    }
    const data = shape.joinedRoom(must(res, previousRoomId ? 'respond_rematch_invite' : 'join_room', { room: room.id }));
    b.enterRoom(room.id, data.player.id);
    await g.screens[i + 1].openLobby(room.id);
    b.startHeartbeat();
  }
  const arrived = await Promise.all(canaries);
  g.canaryMissing += arrived.filter((c) => !c).length;
  g.canaryChecked += arrived.length;
  if (g.cupId) {
    // set_room_cup only *tries* the room lock, which every heartbeat's
    // mark_stale_players_offline holds briefly: retry like a user tapping again.
    let res;
    for (let i = 0; i < 6; i++) {
      res = await host.rpc('set_room_cup', { p_room_id: room.id, p_cup_id: g.cupId });
      if (res.code !== 'CUP_ROOM_LOCKED') break;
      ctx.counters.cupRoomLocked = (ctx.counters.cupRoomLocked ?? 0) + 1;
      await sleep(250);
    }
    must(res, 'set_room_cup', { room: room.id });
  }
  return room;
}

async function acceptFriendInvite(ctx, g, friend, room) {
  must(await g.host.rpc('invite_friend_to_room', { p_room_id: room.id, p_friend_id: friend.userId }), 'invite_friend_to_room');
  await sleep(300);
  const list = shape.roomInvites(must(await friend.rpc('get_my_room_invites'), 'get_my_room_invites'));
  const invite = list.find((i) => i.room_id === room.id);
  if (!invite) throw new StepError('get_my_room_invites', { code: 'INVITE_MISSING' }, { room: room.id });
  const res = await friend.rpc('respond_friend_room_invite', { p_invite_id: invite.id, p_accept: true });
  if (res.error) return res;
  // Returns {room_id, username}, no player row: look the seat up like the app's room stream would.
  const accepted = shape.friendInviteAccepted(res.data);
  const player = await ctx.db.one('select * from public.players where room_id=$1 and user_id=$2', [accepted.room_id, friend.userId]);
  return { data: { room: { id: accepted.room_id }, player } };
}

async function socialSetup(ctx, g) {
  const { host, bots } = g;
  const cup = shape.cupId(must(await host.rpc('create_cup', { p_name: `Cup ${g.index}` }), 'create_cup'));
  const detail = shape.cupDetail(must(await host.rpc('get_cup', { p_cup_id: cup }), 'get_cup'));
  await Promise.all(bots.slice(1).map(async (b) => shape.cupId(must(await b.rpc('join_cup', { p_code: detail.code }), 'join_cup'))));
  g.cupId = cup;
  ctx.expectations.cups.set(cup, { games: 0, rooms: [] });
  g.friend = bots[bots.length - 1];
  const overview = must(await g.friend.rpc('get_friends_overview'), 'get_friends_overview');
  const sent = must(await host.rpc('send_friend_request_by_code', { p_code: shape.friendCode(overview) }), 'send_friend_request_by_code');
  if (sent?.status !== 'sent') throw new shape.ShapeError('send_friend_request_by_code (expected status sent)', sent);
  must(await g.friend.rpc('respond_friend_request', { p_user_id: host.userId, p_accept: true }), 'respond_friend_request');
  await g.screens[bots.length - 1].openHome();
}

/**
 * A host account makes at most this many rooms (create_room plus create_rematch)
 * before the crew is replaced by new accounts. The server allows 30 new rooms
 * per account and hour (20270109000000); bots finish a game in seconds, so
 * without this a long load step would hit that limit and read as a bug.
 */
export const ROOMS_PER_HOST = 10;

/** Plays games in one room until [deadlineAt]. Returns counters. */
export async function playRoom(ctx, rng, { size, deadlineAt, index, roundsPerGame = 3 }) {
  const total = { games: 0, rounds: 0, canaryMissing: 0, canaryChecked: 0, crews: 0 };
  for (let crew = 0; Date.now() < deadlineAt - 15000; crew++) {
    const g = await playCrew(ctx, rng.child(`crew-${crew}`), { size, deadlineAt, index: crew ? `${index}c${crew}` : index, roundsPerGame });
    for (const k of ['games', 'rounds', 'canaryMissing', 'canaryChecked']) total[k] += g[k];
    total.crews += 1;
  }
  return total;
}

async function playCrew(ctx, rng, { size, deadlineAt, index, roundsPerGame }) {
  const bots = await makeBots(ctx, size, { prefix: `g${index}_` });
  const g = { bots, host: bots[0], index, rounds_per_game: roundsPerGame, screens: bots.map((b) => new Screens(b)),
    rounds: 0, games: 0, qualifyingRounds: 0, canaryMissing: 0, canaryChecked: 0, roomIds: [] };
  try {
    await socialSetup(ctx, g);
    let previous = null;
    while (Date.now() < deadlineAt - 15000 && g.games < ROOMS_PER_HOST) {
      const room = await openRoom(ctx, rng, g, previous);
      g.roomIds.push(room.id);
      await Promise.all(g.screens.map((s) => s.closeLobby()));
      await Promise.all(g.screens.map((s) => s.openGame(room.id)));
      g.qualifyingRounds = 0;
      // Canary: start_game flips rooms.status, which every game screen's rooms stream must get.
      const started = bots.map((b) => b.canary(roomUpdated(room.id, 'active'), 20000));
      let roundId = shape.roundId(must(await g.host.rpc('start_game', { p_room_id: room.id }), 'start_game'), 'start_game');
      const arrived = await Promise.all(started);
      g.canaryMissing += arrived.filter((c) => !c).length;
      g.canaryChecked += arrived.length;
      const dupStart = await g.host.rpc('start_game', { p_room_id: room.id });
      ctx.findings.expect(dupStart.data === roundId, 'Retried start_game returned another round', { first: roundId, retry: dupStart.data ?? dupStart.code });
      for (let n = 1; roundId; n++) roundId = await playRound(ctx, rng, g, roundId, n);
      await Promise.all(g.screens.map((s) => s.gameOver(room.id)));
      if (g.qualifyingRounds >= 3 && bots.length >= 3) ctx.expectations.cups.get(g.cupId).games += 1;
      ctx.expectations.cups.get(g.cupId).rooms.push(room.id);
      g.games += 1;
      for (const b of bots) b.stopTimers();
      await Promise.all(g.screens.map((s) => s.closeGame()));
      previous = room.id;
    }
  } finally {
    await Promise.allSettled(g.screens.map((s) => s.closeAll()));
    await teardown(bots);
  }
  return g;
}
