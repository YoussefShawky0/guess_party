import { test } from 'node:test';
import assert from 'node:assert/strict';
import { inspectPayload, makeCatalog, LeakLog, isKeyOnlyDelete } from '../lib/leaks.js';

const WORD = '11111111-1111-4111-8111-111111111111';
const ROOM = '22222222-2222-4222-8222-222222222222';
const ROUND = '33333333-3333-4333-8333-333333333333';
const ME = '44444444-4444-4444-8444-444444444444';
const OTHER = '55555555-5555-4555-8555-555555555555';
const catalog = makeCatalog([{ id: WORD, name: 'كنغر' }]);
const ctx = { userId: 'u', playerIds: new Set([ME]), roomIds: new Set([ROOM]), roundIds: new Set([ROUND]) };
const rules = (r) => [...r.immediate, ...r.deferred].map((h) => h.rule).sort();

test('a live rounds row is an immediate leak, a revealed one is not', () => {
  const live = inspectPayload(ctx, { table: 'rounds', eventType: 'UPDATE', new: { id: ROUND, room_id: ROOM, phase: 'voting', imposter_player_id: OTHER, character_id: WORD } }, catalog);
  assert.ok(rules(live).includes('R1'));
  assert.ok(rules(live).includes('D1'));
  const done = inspectPayload(ctx, { table: 'rounds', eventType: 'UPDATE', new: { id: ROUND, room_id: ROOM, phase: 'results', imposter_player_id: OTHER, character_id: WORD } }, catalog);
  assert.deepEqual(rules(done), []);
});

test('the imposter id inside an ordinary players row is not a leak', () => {
  const r = inspectPayload(ctx, { table: 'players', eventType: 'UPDATE', new: { id: OTHER, room_id: ROOM, username: 'x' } }, catalog);
  assert.deepEqual(rules(r), []);
});

test("another player's vote is deferred, my own is not", () => {
  const other = inspectPayload(ctx, { table: 'votes', eventType: 'INSERT', new: { round_id: ROUND, voter_player_id: OTHER, voted_player_id: ME } }, catalog);
  assert.deepEqual(rules(other), ['D2']);
  const mine = inspectPayload(ctx, { table: 'votes', eventType: 'INSERT', new: { round_id: ROUND, voter_player_id: ME, voted_player_id: OTHER } }, catalog);
  assert.deepEqual(rules(mine), []);
});

test('word by name, foreign rooms, round_participants and used_character_ids', () => {
  const byName = inspectPayload(ctx, { table: 'messages', eventType: 'INSERT', new: { room_id: ROOM, round_id: ROUND, content: 'is it كنغر?' } }, catalog);
  assert.deepEqual(rules(byName), ['D1']);
  const foreign = inspectPayload(ctx, { table: 'players', eventType: 'INSERT', new: { id: OTHER, room_id: OTHER } }, catalog);
  assert.deepEqual(rules(foreign), ['D3']);
  const foreignRound = inspectPayload(ctx, { table: 'hints', eventType: 'INSERT', new: { round_id: OTHER, player_id: OTHER, content: 'h' } }, catalog);
  assert.deepEqual(rules(foreignRound), ['D3']);
  const rp = inspectPayload(ctx, { table: 'round_participants', eventType: 'INSERT', new: { round_id: ROUND, player_id: ME } }, catalog);
  assert.ok(rules(rp).includes('R3'));
  const used = inspectPayload(ctx, { table: 'rooms', eventType: 'UPDATE', new: { id: ROOM, used_character_ids: [WORD] } }, catalog);
  assert.ok(rules(used).includes('R4'));
  const clean = inspectPayload(ctx, { table: 'rooms', eventType: 'UPDATE', new: { id: ROOM, used_character_ids: [] } }, catalog);
  assert.deepEqual(rules(clean), []);
});

test('key-only deletes are counted, not judged', () => {
  const p = { table: 'players', eventType: 'DELETE', new: {}, old: { id: OTHER } };
  assert.equal(isKeyOnlyDelete(p), true);
  const r = inspectPayload(ctx, p, catalog);
  assert.deepEqual(rules(r), []);
  const log = new LeakLog(2);
  log.record({ userId: 'u' }, r);
  assert.equal(log.keyOnlyDeletes, 1);
});

test('leak log keeps deferred hits until drained and caps immediate evidence', () => {
  const log = new LeakLog(1);
  const hit = inspectPayload(ctx, { table: 'rounds', eventType: 'UPDATE', new: { id: ROUND, room_id: ROOM, phase: 'hints' } }, catalog);
  log.record({ userId: 'u' }, hit);
  log.record({ userId: 'u' }, hit);
  assert.equal(log.counts.R1, 2);
  assert.equal(log.immediate.length, 1);
  const d = inspectPayload(ctx, { table: 'votes', eventType: 'INSERT', new: { round_id: ROUND, voter_player_id: OTHER, voted_player_id: ME } }, catalog);
  log.record({ userId: 'u' }, d);
  assert.equal(log.drainDeferred().length, 1);
  assert.equal(log.drainDeferred().length, 0);
});
