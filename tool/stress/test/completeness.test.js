import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, writeFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { Findings } from '../lib/findings.js';
import { renderMarkdown } from '../lib/report.js';
import { migrationPresent, needsMigration, NotApplicable, realSignInProblem, callCount, LIMITS_MIGRATION } from '../lib/completeness.js';
import { fixedClockSql, FIXED_NOW } from '../lib/season.js';
import { mutate, isRefusal, changedTables } from '../scenarios/abuse-more.js';
import { isTooMany, LIMITS } from '../scenarios/prelaunch-limits.js';
import { ROOMS_PER_HOST } from '../lib/game.js';

test('a skipped mandatory scenario is INCOMPLETE, not PASS', () => {
  const f = new Findings(1);
  assert.equal(f.verdict, 'PASS');
  assert.equal(f.passed, true);
  f.incomplete('Scenario not run: run deadline', 'races', { key: 'skip-races' });
  assert.equal(f.verdict, 'INCOMPLETE');
  assert.equal(f.passed, false);
  assert.equal(f.failed, false);
  f.fail('x', {});
  assert.equal(f.verdict, 'FAIL');
});

test('a warning or a not-applicable skip does not make a run incomplete', () => {
  const f = new Findings(1);
  f.warn('Scenario skipped (not applicable): limits', 'needs migration', { key: 'n-a' });
  assert.equal(f.verdict, 'PASS');
});

test('the summary says INCOMPLETE and lists what did not run', () => {
  const f = new Findings(1);
  f.incomplete('Repetitions skipped: run deadline (race)', { done: 0, planned: 1 });
  const md = renderMarkdown({
    verdict: f.verdict, findings: f.items, options: { seed: 1, profile: 'pr', steps: [2], minPlayers: 4, maxPlayers: 6 }, checks: 1,
    auth: { tokenMode: 'mint' }, scenarios: [], metrics: { calls: {}, http5xx: [], refusals5xx: {}, egressBytes: 0, realtime: { total: 0, bytes: 0, delayMs: {}, byTable: {} }, channels: { subscribed: 0, failed: 0, failures: {} } },
    steps: [], notCovered: [],
  });
  assert.match(md, /# Server stress: INCOMPLETE/);
  assert.match(md, /Left out/);
  assert.match(md, /Repetitions skipped/);
});

test('the limits scenarios skip while their migration is absent and run once it exists', async () => {
  const dir = mkdtempSync(join(tmpdir(), 'mig-'));
  try {
    assert.equal(migrationPresent(LIMITS_MIGRATION, dir), false);
    let ran = false;
    const run = needsMigration(LIMITS_MIGRATION, async () => { ran = true; return 'ok'; }, dir);
    await assert.rejects(run({}, {}, 0), (e) => e instanceof NotApplicable && e.reason.includes(LIMITS_MIGRATION));
    assert.equal(ran, false);
    writeFileSync(join(dir, LIMITS_MIGRATION), '-- x');
    assert.equal(await run({}, {}, 0), 'ok');
    assert.equal(ran, true);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test('the real guest sign-in proof needs one anonymous sign-in with an RPC', () => {
  assert.equal(realSignInProblem({ realSample: { anonymous: 3, password: 2, errors: [] } }), null);
  assert.equal(realSignInProblem({ realSample: { anonymous: 1, password: 0, errors: ['x'] } }), null);
  assert.match(realSignInProblem({ realSample: { anonymous: 0, password: 2, errors: ['anonymous: boom'] } }), /anonymous: boom/);
  assert.ok(realSignInProblem(undefined));
});

test('callCount adds every label', () => {
  assert.equal(callCount({ calls: new Map([['a', { n: 3 }], ['b', { n: 4 }]]) }), 7);
});

test('the season clock helper fixes an instant inside the first season and refuses odd input', () => {
  assert.match(fixedClockSql(), /select timestamptz '2027-01-10 12:00:00\+02';/);
  assert.match(FIXED_NOW, /^2027-01-/);
  assert.throws(() => fixedClockSql("2027-01-10'; drop table x;--"));
});

test('bad-input mutations cover nulls, text, uuids, numbers and booleans one field at a time', () => {
  const m = mutate({ p_id: '11111111-1111-1111-1111-111111111111', p_text: 'ok', p_n: 5, p_b: true }, { extraNums: { p_n: [14] } });
  const labels = m.map((x) => x.label);
  for (const l of ['all nulls', 'p_id=not-a-uuid', 'p_text=huge', 'p_text=zw', 'p_text=rtl', 'p_text=nul', 'p_text=sql', 'p_n=-1', 'p_n=2147483648', 'p_n=14', 'p_b=maybe']) assert.ok(labels.includes(l), l);
  assert.equal(m.find((x) => x.label === 'p_text=huge').p.p_text.length, 200000);
  assert.equal(m.find((x) => x.label === 'p_text=huge').p.p_n, 5); // every other field stays valid
});

test('a refusal is judged by its message, and a success is never one', () => {
  assert.equal(isRefusal({ error: { message: 'INVITE_NOT_FOUND' } }, 'INVITE_NOT_FOUND'), true);
  assert.equal(isRefusal({ error: { message: 'OTHER' } }, 'INVITE_NOT_FOUND'), false);
  assert.equal(isRefusal({ error: { message: 'permission denied' } }, true), true);
  assert.equal(isRefusal({ data: 1 }, true), false);
  assert.deepEqual(changedTables({ a: '1', b: '2' }, { a: '1', b: '3' }), ['b']);
});

test('limit refusals are HTTP 429 with SQLSTATE PT429 and the named message', () => {
  assert.equal(isTooMany({ status: 429, error: { code: 'PT429', message: 'TOO_MANY_CHANGES' } }, 'TOO_MANY_CHANGES'), true);
  assert.equal(isTooMany({ status: 429, error: { code: 'PT429', message: 'TOO_MANY_ROOMS' } }, 'TOO_MANY_CHANGES'), false);
  assert.equal(isTooMany({ status: 500, error: { code: 'PT429', message: 'TOO_MANY_ROOMS' } }, 'TOO_MANY_ROOMS'), false);
  assert.deepEqual(LIMITS, { changes: 20, onlinePer10Min: 60, roomsPerHour: 30, silentHostSeconds: 100 });
});

test('normal bots stay below the limits', () => {
  // One host account makes at most ROOMS_PER_HOST rooms (a game takes seconds, not minutes).
  assert.ok(ROOMS_PER_HOST <= LIMITS.roomsPerHour / 2);
  // A heartbeat every 25 s is at most 24 writes in 10 minutes, below 60 coming online.
  assert.ok((600 / 25) < LIMITS.onlinePer10Min);
  // A bot writes one hint and at most two votes per round, far below 20 changes.
  assert.ok(3 < LIMITS.changes);
});
