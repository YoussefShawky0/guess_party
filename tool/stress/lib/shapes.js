// Every RPC response the harness reads, parsed strictly against the SQL that
// builds it. A wrong shape throws ShapeError carrying the JSON it got, so a
// mismatch is one clear failure instead of `undefined` sent to the next call.

export class ShapeError extends Error {
  constructor(what, got) {
    let text;
    try {
      text = JSON.stringify(got);
    } catch {
      text = String(got);
    }
    super(`unexpected ${what} shape: ${String(text).slice(0, 300)}`);
    this.step = `shape: ${what}`;
    this.code = 'SHAPE';
    this.extra = { got };
  }
}

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const isObj = (v) => v !== null && typeof v === 'object' && !Array.isArray(v);
const isUuid = (v) => typeof v === 'string' && UUID.test(v);

function need(ok, what, got) {
  if (!ok) throw new ShapeError(what, got);
}

/** get_friends_overview: { me: {user_id, display_name, avatar_id, friend_code}, friends, incoming, outgoing, blocked } */
export function friendCode(overview) {
  const code = overview?.me?.friend_code;
  need(isObj(overview) && typeof code === 'string' && /^[A-HJ-NP-Z2-9]{8}$/.test(code), 'get_friends_overview', overview);
  return code;
}

/** create_room / create_rematch: { room: rooms row, players: [players rows] } */
export function createdRoom(data) {
  need(isObj(data) && isObj(data.room) && isUuid(data.room.id) && typeof data.room.room_code === 'string', 'create_room', data);
  need(Array.isArray(data.players), 'create_room players', data);
  const host = data.players.find((p) => p?.is_host === true);
  need(host && isUuid(host.id), 'create_room host player', data);
  return { room: data.room, hostPlayer: host, players: data.players };
}

/** join_room / respond_rematch_invite: { room, player } */
export function joinedRoom(data) {
  need(isObj(data) && isObj(data.room) && isUuid(data.room.id) && isObj(data.player) && isUuid(data.player.id), 'join_room', data);
  return { room: data.room, player: data.player };
}

/** respond_friend_room_invite (accept): { room_id, username } — no player row. */
export function friendInviteAccepted(data) {
  need(isObj(data) && isUuid(data.room_id) && typeof data.username === 'string', 'respond_friend_room_invite', data);
  return data;
}

/** get_my_room_invites: [{ id, room_id, expires_in_seconds, inviter }] */
export function roomInvites(data) {
  need(Array.isArray(data) && data.every((i) => isObj(i) && isUuid(i.id) && isUuid(i.room_id)), 'get_my_room_invites', data);
  return data;
}

/** create_cup / join_cup: { id } */
export function cupId(data) {
  need(isObj(data) && isUuid(data.id), 'cup id', data);
  return data.id;
}

/** get_cup: { id, name, code, ends_in_seconds, games, members } */
export function cupDetail(data) {
  need(isObj(data) && isUuid(data.id) && typeof data.code === 'string' && Number.isInteger(data.games)
    && Array.isArray(data.members), 'get_cup', data);
  return data;
}

/** start_game / create_next_round / get_current_round_id: a bare uuid. */
export function roundId(data, what = 'round id') {
  need(isUuid(data), what, data);
  return data;
}

/** finalize_voting: { round_id, phase, scores: {player_id: int}, already_finalized } */
export function finalizeResult(data) {
  need(isObj(data) && isObj(data.scores) && typeof data.already_finalized === 'boolean', 'finalize_voting', data);
  need(Object.entries(data.scores).every(([k, v]) => isUuid(k) && Number.isInteger(v)), 'finalize_voting scores', data);
  return data;
}

/** get_vote_state: { votes: {voter: target}, submitted_count, required_count, all_required_submitted } */
export function voteState(data) {
  need(isObj(data) && isObj(data.votes) && typeof data.all_required_submitted === 'boolean'
    && Number.isInteger(data.submitted_count) && Number.isInteger(data.required_count), 'get_vote_state', data);
  return data;
}

/** get_round_for_player_v2: SETOF row; empty for a non-participant. */
export function roundRow(data) {
  need(Array.isArray(data), 'get_round_for_player_v2', data);
  const row = data[0] ?? null;
  if (row) need(isUuid(row.id) && Array.isArray(row.participant_ids) && typeof row.phase === 'string', 'get_round_for_player_v2 row', row);
  return row;
}

/** send_chat_message: { id, room_id, round_id, player_id, ... } */
export function chatSent(data) {
  need(isObj(data) && isUuid(data.id), 'send_chat_message', data);
  return data;
}

/** mark_stale_players_offline: integer count. */
export function staleCount(data) {
  need(Number.isInteger(data), 'mark_stale_players_offline', data);
  return data;
}
