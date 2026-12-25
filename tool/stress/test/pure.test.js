import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createHmac } from 'node:crypto';
import { makeRng, rngFor, hash32 } from '../lib/rng.js';
import { mintAccessToken, decodePayload, signHs256 } from '../lib/jwt.js';
import { percentile, summarize, labelFor, Metrics } from '../lib/metrics.js';
import { Findings } from '../lib/findings.js';
import { freePlanCapacity, realisticGameMinutes } from '../lib/capacity.js';
import { renderMarkdown } from '../lib/report.js';

test('rng is deterministic per seed and label', () => {
  const a = makeRng(7);
  const b = makeRng(7);
  assert.deepEqual([a.next(), a.int(1, 6), a.uuid()], [b.next(), b.int(1, 6), b.uuid()]);
  assert.notEqual(rngFor(1, 'x').next(), rngFor(1, 'y').next());
  assert.equal(hash32('abc'), hash32('abc'));
  const u = makeRng(3).uuid();
  assert.match(u, /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/);
  const r = makeRng(9);
  for (let i = 0; i < 200; i++) {
    const v = r.int(4, 10);
    assert.ok(v >= 4 && v <= 10);
  }
  assert.match(makeRng(1).token('hint'), /^hint-[0-9a-z]+$/);
});

test('minted token is a valid HS256 JWT with the authenticated role', () => {
  const secret = 'super-secret-jwt-token-with-at-least-32-characters-long';
  const t = mintAccessToken({ secret, userId: 'u1', email: 'e@example.com', nowSec: 1000 });
  const [h, p, s] = t.split('.');
  assert.equal(createHmac('sha256', secret).update(`${h}.${p}`).digest('base64url'), s);
  const payload = decodePayload(t);
  assert.equal(payload.sub, 'u1');
  assert.equal(payload.role, 'authenticated');
  assert.equal(payload.aud, 'authenticated');
  assert.equal(payload.exp, 1000 + 3 * 3600);
  assert.throws(() => signHs256({}, 'short'));
});

test('percentiles and call labels', () => {
  assert.equal(percentile([], 50), null);
  assert.equal(percentile([1, 2, 3, 4], 50), 2);
  assert.equal(percentile([1, 2, 3, 4], 99), 4);
  assert.deepEqual(summarize([5, 1, 3]), { n: 3, p50: 3, p95: 5, p99: 5, max: 5 });
  assert.equal(labelFor('POST', 'http://127.0.0.1:54321/rest/v1/rpc/start_game'), 'rpc start_game');
  assert.equal(labelFor('PATCH', 'http://127.0.0.1:54321/rest/v1/players?id=eq.1'), 'PATCH players');
  const m = new Metrics();
  m.call('rpc x', 10, 200, null, 100);
  m.call('rpc x', 30, 500, 'boom', 5);
  m.realtime('room1', 'players', 12, 50);
  const j = m.toJSON();
  assert.equal(j.calls['rpc x'].n, 2);
  assert.equal(j.calls['rpc x'].bytes, 105);
  assert.equal(j.realtime.byTable.players, 1);
});

test('findings dedupe and expect', () => {
  const f = new Findings(5);
  f.scenario = 's1';
  assert.equal(f.expect(true, 'a', 'x'), true);
  f.expect(false, 'broken', { a: 1 });
  f.expect(false, 'broken', { a: 2 });
  assert.equal(f.items.length, 1);
  assert.equal(f.items[0].count, 2);
  assert.equal(f.items[0].seed, 5);
  assert.equal(f.failed, true);
  f.ownRoom('r1');
  f.scenario = 's2';
  assert.equal(f.ownerOf('r1'), 's1');
});

test('free plan arithmetic shows its work', () => {
  const minutes = realisticGameMinutes();
  assert.equal(minutes, 12.5);
  const c = freePlanCapacity({
    avgPlayers: 8, games: 10, eventMessagesPerGame: 2000, heartbeatMessagesPerRoomMinute: 154, realGameMinutes: minutes,
    dbBytesPerGame: 200000, dbBytesNow: 50 * 1024 * 1024, eventEgressPerGame: 3e6, timeEgressPerPlayerMinute: 2000,
  });
  assert.equal(c.rows.find((r) => r.limit.startsWith('concurrent rooms by 200')).value, 25);
  const perGame = 2000 + 154 * 12.5;
  assert.equal(c.rows.find((r) => r.limit === 'realtime messages per human game').value, perGame);
  assert.equal(c.rows.find((r) => r.limit.startsWith('games per month by 2,000,000')).value, Math.floor(2e6 / perGame));
  assert.equal(c.concurrentRooms, Math.min(25, Math.floor(100 / (perGame / (12.5 * 60)))));
  assert.ok(c.rows.every((r) => typeof r.formula === 'string' && r.formula.length > 0));
});

test('markdown report renders failures with seed and evidence', () => {
  const md = renderMarkdown({
    options: { seed: 9, profile: 'pr', steps: [2], minPlayers: 4, maxPlayers: 6 },
    checks: 3,
    auth: { tokenMode: 'mint' },
    findings: [{ severity: 'fail', title: 'Vote | late', scenario: 'race', seed: 9, evidence: '{"round":"r"}', count: 1 }],
    scenarios: [{ name: 'race', result: 'FAIL', seconds: 1.2 }],
    metrics: new Metrics().toJSON(),
    notCovered: ['x'],
  });
  assert.match(md, /# Server stress: FAIL/);
  assert.match(md, /seed 9/);
  assert.match(md, /Runner speed is not the hosted server's speed/);
});
