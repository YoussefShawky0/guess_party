// Response parsing against sample JSON shaped exactly like the SQL builds it
// (file and function named on each sample).
import { test } from 'node:test';
import assert from 'node:assert/strict';
import * as shape from '../lib/shapes.js';
import { classifyHttpError, isServerFault } from '../lib/metrics.js';

const U = (n) => `00000000-0000-4000-8000-${String(n).padStart(12, '0')}`;

// 20261222000000_friends.sql get_friends_overview:
// { me: friend_person(...) || {friend_code}, friends, incoming, outgoing, blocked }
const overview = {
  me: { user_id: U(1), display_name: 'Host', avatar_id: 'a03', friend_code: 'K7M2QX9P' },
  friends: [], incoming: [], outgoing: [{ user_id: U(2), display_name: 'Bo', avatar_id: null }], blocked: [],
};

test('get_friends_overview: the code is me.friend_code, not a top-level key', () => {
  assert.equal(shape.friendCode(overview), 'K7M2QX9P');
  assert.throws(() => shape.friendCode({ friend_code: 'K7M2QX9P' }), shape.ShapeError);
  // Alphabet ABCDEFGHJKLMNPQRSTUVWXYZ23456789: no I, O, 0, 1.
  assert.throws(() => shape.friendCode({ me: { friend_code: 'K7M2QX9O' } }), shape.ShapeError);
});

// 20261213000000_local_player_order.sql create_room: { room: to_jsonb(rooms), players: [to_jsonb(players)] }
const room = { id: U(10), room_code: '482913', status: 'waiting', max_rounds: 3, max_players: 6, game_mode: 'online', host_id: U(1) };
const hostRow = { id: U(11), room_id: U(10), user_id: U(1), username: 'Host', is_host: true, is_online: true, score: 0 };

test('create_room / create_rematch: room plus the host row', () => {
  const r = shape.createdRoom({ room, players: [hostRow] });
  assert.equal(r.room.id, U(10));
  assert.equal(r.hostPlayer.id, U(11));
  assert.throws(() => shape.createdRoom({ room, players: [] }), /host player/);
  assert.throws(() => shape.createdRoom({ id: U(10) }), shape.ShapeError);
});

test('join_room / respond_rematch_invite: { room, player }', () => {
  const j = shape.joinedRoom({ room, player: { ...hostRow, id: U(12), is_host: false } });
  assert.equal(j.player.id, U(12));
  assert.throws(() => shape.joinedRoom({ room_id: U(10), player_id: U(12) }), shape.ShapeError);
});

test('respond_friend_room_invite: { room_id, username } and no player row', () => {
  assert.equal(shape.friendInviteAccepted({ room_id: U(10), username: 'Bo' }).room_id, U(10));
  assert.throws(() => shape.friendInviteAccepted({ room: room, player: hostRow }), shape.ShapeError);
});

test('get_my_room_invites: array of { id, room_id, expires_in_seconds, inviter }', () => {
  const list = [{ id: U(20), room_id: U(10), expires_in_seconds: 1799, inviter: { user_id: U(1), display_name: 'Host', avatar_id: null } }];
  assert.equal(shape.roomInvites(list)[0].id, U(20));
  assert.deepEqual(shape.roomInvites([]), []);
  assert.throws(() => shape.roomInvites({ invites: list }), shape.ShapeError);
});

// 20261225000000_group_cup.sql: create_cup/join_cup { id }; get_cup { id, name, code, ends_in_seconds, games: count, members: [] }
test('cups: ids and get_cup detail (games is a number, members an array)', () => {
  assert.equal(shape.cupId({ id: U(30) }), U(30));
  const detail = { id: U(30), name: 'Cup', code: 'AB12CD', ends_in_seconds: 600000, games: 0, members: [{ id: U(31), is_me: true }] };
  assert.equal(shape.cupDetail(detail).code, 'AB12CD');
  assert.throws(() => shape.cupDetail({ ...detail, games: [] }), shape.ShapeError);
  assert.throws(() => shape.cupId(U(30)), shape.ShapeError);
});

test('start_game / create_next_round: a bare uuid', () => {
  assert.equal(shape.roundId(U(40)), U(40));
  assert.throws(() => shape.roundId({ id: U(40) }), shape.ShapeError);
});

// 20261229000000_backend_easy_fixes.sql finalize_voting
test('finalize_voting: { round_id, phase, scores: {player: int}, already_finalized }', () => {
  const f = { round_id: U(40), phase: 'results', scores: { [U(11)]: 10, [U(12)]: 0 }, already_finalized: false };
  assert.equal(shape.finalizeResult(f).scores[U(11)], 10);
  assert.throws(() => shape.finalizeResult({ ...f, scores: [] }), shape.ShapeError);
  assert.throws(() => shape.finalizeResult({ ...f, already_finalized: 'no' }), shape.ShapeError);
});

// production_schema get_vote_state
test('get_vote_state: votes object plus counts', () => {
  const v = { votes: { [U(11)]: U(12) }, submitted_count: 1, required_count: 4, all_required_submitted: false };
  assert.equal(shape.voteState(v).required_count, 4);
  assert.throws(() => shape.voteState({ votes: [] }), shape.ShapeError);
});

// get_round_for_player_v2 RETURNS TABLE(...): always an array
test('get_round_for_player_v2: first row of the array, empty for outsiders', () => {
  const row = { id: U(40), room_id: U(10), character_id: null, round_number: 1, phase: 'hints', imposter_player_id: U(11), participant_ids: [U(11), U(12)] };
  assert.equal(shape.roundRow([row]).id, U(40));
  assert.equal(shape.roundRow([]), null);
  assert.throws(() => shape.roundRow(row), shape.ShapeError);
});

// 20261228000000_chat_questions.sql send_chat_message: jsonb_build_object(id, ...)
test('send_chat_message: object with the new message id', () => {
  assert.equal(shape.chatSent({ id: U(50), room_id: U(10), round_id: U(40), content: 'hi', asked_player_id: null, reply_to_id: null }).id, U(50));
  assert.throws(() => shape.chatSent([{ id: U(50) }]), shape.ShapeError);
});

test('HTTP errors: business refusals sent as 500 are not server faults', () => {
  const body = (code, message) => JSON.stringify({ code, details: null, hint: null, message });
  assert.equal(classifyHttpError(500, body('P0002', 'ROOM_NOT_FOUND')).kind, 'refusal-as-5xx');
  assert.equal(classifyHttpError(500, body('P0001', 'VOTES_INCOMPLETE')).kind, 'refusal-as-5xx');
  assert.equal(classifyHttpError(400, body('P0001', 'VOTING_PHASE_REQUIRED')).kind, 'refusal');
  assert.equal(classifyHttpError(403, body('42501', 'HOST_REQUIRED')).code, 'HOST_REQUIRED');
  for (const [status, b] of [
    [500, body('40P01', 'deadlock detected')],
    [500, body('XX000', 'internal error')],
    [500, body('57014', 'canceling statement due to statement timeout')],
    [500, body('P0001', 'Some sentence, not a code')],
    [500, body('P0002', 'query returned no rows')],
    [502, 'Bad Gateway'],
    [503, body('PGRST000', 'Database client error')],
    [504, ''],
  ]) {
    assert.equal(classifyHttpError(status, b).kind, 'server', `${status} ${b}`);
  }
  assert.equal(isServerFault({ status: 500, error: { code: 'P0002', message: 'ROUND_NOT_FOUND' } }), false);
  assert.equal(isServerFault({ status: 500, error: { code: '40P01', message: 'deadlock detected' } }), true);
  assert.equal(isServerFault({ status: 409, error: { code: '23505', message: 'USERNAME_TAKEN' } }), false);
});
