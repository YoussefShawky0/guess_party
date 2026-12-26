import { test } from 'node:test';
import assert from 'node:assert/strict';
import { Findings } from '../lib/findings.js';
import { rowIdentity, INVARIANTS } from '../lib/invariants.js';
import { isHeartbeatOnly, roomUpdated, playerArrived } from '../lib/events.js';
import { guessEstimate, guessOutcome, limitedGuessRate, CODE_LIMIT, ROOM_CODE } from '../lib/capacity.js';

test('a broken row seen again after a later step is not a new occurrence', () => {
  const f = new Findings(1);
  f.fail('Invariant broken: x', {}, { key: 'inv-x-room1', once: true });
  f.fail('Invariant broken: x', {}, { key: 'inv-x-room1', once: true });
  assert.equal(f.items[0].count, 1);
  f.fail('Deadlock', {}, { key: 'd' });
  f.fail('Deadlock', {}, { key: 'd' });
  assert.equal(f.items[1].count, 2);
});

test('row identity ignores drifting values (scores) and keeps ids', () => {
  const a = { room_id: 'r', player_id: 'p', score: 10, expected: 20 };
  const b = { room_id: 'r', player_id: 'p', score: 30, expected: 40 };
  assert.equal(rowIdentity(a), rowIdentity(b));
  assert.notEqual(rowIdentity(a), rowIdentity({ ...a, player_id: 'q' }));
});

test('no invariant judges late votes by created_at (both stamps are transaction start)', () => {
  for (const inv of INVARIANTS) assert.doesNotMatch(inv.sql, /created_at\s*>\s*rd\.scores_finalized_at/);
});

test('heartbeat echo = players UPDATE that changed only last_seen_at', () => {
  const row = { id: 'p', room_id: 'r', user_id: 'u', is_online: true, score: 0, last_seen_at: '2026-12-26T10:00:00Z' };
  assert.equal(isHeartbeatOnly(row, { ...row, last_seen_at: '2026-12-26T10:00:25Z' }), true);
  assert.equal(isHeartbeatOnly(row, { ...row, is_online: false }), false);
  assert.equal(isHeartbeatOnly(row, { ...row, score: 10, last_seen_at: 'x' }), false);
  // finalize_voting's "score + 0" rewrite arrives as an unchanged row: not a heartbeat.
  assert.equal(isHeartbeatOnly(row, { ...row }), false);
});

test('canary matchers pick events that still reach clients', () => {
  const start = roomUpdated('r', 'active');
  assert.equal(start({ table: 'rooms', eventType: 'UPDATE', new: { id: 'r', status: 'active' } }), true);
  assert.equal(start({ table: 'rooms', eventType: 'UPDATE', new: { id: 'r', status: 'waiting' } }), false);
  const join = playerArrived('r', 'u');
  assert.equal(join({ table: 'players', eventType: 'INSERT', new: { room_id: 'r', user_id: 'u' } }), true);
  assert.equal(join({ table: 'players', eventType: 'INSERT', new: { room_id: 'other', user_id: 'u' } }), false);
});

test('code guessing: honest expected time from the measured rate and live rooms', () => {
  assert.equal(ROOM_CODE.size, ROOM_CODE.last - ROOM_CODE.first + 1);
  // CI 51857902050: 1955.6 guesses/s with 2 waiting rooms.
  const e = guessEstimate({ rate: 1955.6, existing: 30, waiting: 2 });
  assert.equal(e.expectedSecondsToAWaitingRoom, Math.round(((900001 / 3) / 1955.6) * 10) / 10); // ~153 s
  assert.equal(e.expectedGuessesToAnyRoom, Math.round(900001 / 31));
  assert.ok(e.expectedSecondsToAWaitingRoomIf100Waiting < 5);
  assert.equal(guessEstimate({ rate: 100, existing: 0, waiting: 0 }).expectedSecondsToAnyRoom, null);
});

test('code guessing: the limit refusal is neither a miss nor a found room', () => {
  const o = guessOutcome({ ROOM_NOT_FOUND: 10, TOO_MANY_ATTEMPTS: 900, JOINED: 1, ROOM_FULL: 1, ROOM_ALREADY_STARTED: 2 });
  assert.deepEqual(o, { misses: 10, limited: 900, found: 4, answered: 14 });
  assert.deepEqual(guessOutcome({}), { misses: 0, limited: 0, found: 0, answered: 0 });
});

test('code guessing: one account gets 10 guesses per 10 minutes', () => {
  assert.deepEqual(CODE_LIMIT, { misses: 10, windowSeconds: 600 });
  assert.equal(limitedGuessRate(), 10 / 600);
  // 2 waiting rooms: (900001 / 3) / (1/60) s, about 208 days for one account.
  const e = guessEstimate({ rate: limitedGuessRate(), existing: 30, waiting: 2 });
  assert.equal(e.expectedSecondsToAWaitingRoom, Math.round(((900001 / 3) / (10 / 600)) * 10) / 10);
});
