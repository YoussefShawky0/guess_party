// What the Flutter app does on each screen, with its real reactions:
//   waiting room: room_details_<id> channel (rooms UPDATE), players stream,
//                 room_invites stream, 10 s poll, 25 s heartbeat + stale cleanup
//   game screen:  round_revisions stream -> getRoundSnapshot (4 calls),
//                 players stream, rooms stream -> round follow,
//                 chat_messages_<roundId> (messages INSERT) -> username select
//   home:         friend_room_invites stream -> get_my_room_invites

import { roundRow, voteState } from './shapes.js';

/** getRoundSnapshot: v2 rpc, character, hints, vote state. */
export async function roundSnapshot(bot, roundId) {
  const v2 = await bot.rpc('get_round_for_player_v2', { p_round_id: roundId });
  const row = v2.error ? null : roundRow(v2.data); // RETURNS TABLE: always an array
  if (!row) return { error: v2.code ?? 'ROUND_PARTICIPANT_REQUIRED', row: null };
  const tasks = [
    bot.from('hints').select('player_id, content').eq('round_id', roundId),
    bot.rpc('get_vote_state', { p_round_id: roundId }),
  ];
  if (row.character_id) tasks.push(bot.from('characters').select('*').eq('id', row.character_id).single());
  const [hints, votes] = await Promise.all(tasks);
  return { row, hints: hints.data ?? [], voteState: votes.error ? null : voteState(votes.data) };
}

function coalesced(fn) {
  let running = false;
  let again = false;
  const run = async () => {
    if (running) {
      again = true;
      return;
    }
    running = true;
    try {
      do {
        again = false;
        await fn();
      } while (again);
    } catch {
      // the app retries on the next event; errors are counted per call
    } finally {
      running = false;
    }
  };
  return run;
}

export class Screens {
  constructor(bot) {
    this.bot = bot;
    this.lobby = [];
    this.game = [];
    this.round = [];
    this.stopPoll = null;
    this.currentRound = null;
    this.lastSnapshot = null;
  }

  async #track(list, promise) {
    const res = await promise;
    if (res?.channel) list.push(res.channel);
    return res;
  }

  /** Waiting room. Returns subscription results (ok flags). */
  async openLobby(roomId) {
    const bot = this.bot;
    const results = await Promise.all([
      this.#track(
        this.lobby,
        bot.subscribe(`room_details_${roomId}`, [{ table: 'rooms', event: 'UPDATE', filter: `id=eq.${roomId}` }]),
      ),
      this.#track(this.lobby, bot.appStream('players', 'room_id', roomId)),
      this.#track(this.lobby, bot.appStream('room_invites', 'room_id', roomId)),
    ]);
    this.stopPoll = bot.startRoomPoll();
    return results;
  }

  async closeLobby() {
    this.stopPoll?.();
    this.stopPoll = null;
    for (const ch of this.lobby.splice(0)) await this.bot.removeChannel(ch);
  }

  /** Game screen for a room (players + rooms streams), kept across rounds. */
  async openGame(roomId) {
    const bot = this.bot;
    const follow = coalesced(async () => {
      const r = await bot.rpc('get_current_round_id', { p_room_id: roomId });
      if (r.data && r.data !== this.currentRound) {
        this.lastSnapshot = await roundSnapshot(bot, r.data);
      }
    });
    return Promise.all([
      this.#track(this.game, bot.appStream('players', 'room_id', roomId)),
      this.#track(
        this.game,
        bot.appStream('rooms', 'id', roomId, (p) => {
          if (p.new?.status && p.new.status !== 'finished') follow();
        }),
      ),
    ]);
  }

  /** One round: revision stream and chat channel, like GameCubit/ChatCubit. */
  async openRound(roomId, roundId) {
    const bot = this.bot;
    for (const ch of this.round.splice(0)) await bot.removeChannel(ch);
    this.currentRound = roundId;
    bot.enterRound(roundId);
    const refresh = coalesced(async () => {
      this.lastSnapshot = await roundSnapshot(bot, roundId);
    });
    const results = await Promise.all([
      this.#track(this.round, bot.appStream('round_revisions', 'round_id', roundId, () => refresh())),
      this.#track(
        this.round,
        bot.subscribe(`chat_messages_${roundId}`, [
          {
            table: 'messages',
            event: 'INSERT',
            filter: `round_id=eq.${roundId}`,
            handler: (p) => {
              const pid = p.new?.player_id;
              if (pid) bot.from('players').select('username').eq('id', pid).maybeSingle().then(() => {}, () => {});
            },
          },
        ]),
      ),
      bot.rpc('list_chat_messages', {
        p_room_id: roomId,
        p_round_id: roundId,
        p_before_created_at: null,
        p_before_id: null,
        p_limit: 30,
      }),
    ]);
    return results.slice(0, 2);
  }

  async closeGame() {
    for (const ch of [...this.round.splice(0), ...this.game.splice(0)]) await this.bot.removeChannel(ch);
  }

  /** Home screen invite listener (friends feature). */
  async openHome() {
    const bot = this.bot;
    const refresh = coalesced(async () => {
      await bot.rpc('get_my_room_invites');
    });
    this.home ??= [];
    return this.#track(this.home, bot.appStream('friend_room_invites', 'invitee_id', bot.userId, () => refresh()));
  }

  /** Game Over screen calls. */
  async gameOver(roomId) {
    const bot = this.bot;
    return Promise.all([
      bot.rpc('get_room_cup', { p_room_id: roomId }),
      bot.rpc('sync_my_weekly_challenges'),
      bot.rpc('get_my_stats'),
    ]);
  }

  async closeAll() {
    await this.closeLobby();
    await this.closeGame();
    for (const ch of (this.home ?? []).splice(0)) await this.bot.removeChannel(ch);
  }
}
