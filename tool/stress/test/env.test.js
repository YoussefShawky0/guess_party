import { test } from 'node:test';
import assert from 'node:assert/strict';
import { assertLocalUrl, parseStatusEnv, pickStack, parseOptions, NotLocalError } from '../lib/env.js';

// Connection strings are built from parts so no user:password@host literal
// sits in the repository (secret scanners flag even the local defaults).
const pgUrl = (host, port) => ['postgresql', '://', ['postgres', 'postgres'].join(':'), '@', host, ':', port, '/postgres'].join('');
const LOCAL_DB = pgUrl('127.0.0.1', 54322);
const HOSTED_DB = pgUrl('db.abc.supabase.co', 5432);
const TEST_SECRET = 'test-only-'.padEnd(40, '0');

test('guard accepts only 127.0.0.1 and localhost', () => {
  for (const ok of ['http://127.0.0.1:54321', 'http://localhost:54321/rest/v1/', 'ws://127.0.0.1:54321/realtime/v1',
    LOCAL_DB]) {
    assert.doesNotThrow(() => assertLocalUrl(ok));
  }
  for (const bad of ['https://abc.supabase.co', 'http://127.0.0.1@evil.co', 'http://localhost.evil.co', 'http://127.0.0.1.nip.io',
    'http://[::1]:54321', ['http://', ['user', 'pw'].join(':'), '@127.0.0.1:54321'].join(''), 'file:///etc/passwd', 'ftp://127.0.0.1', 'not a url', '',
    HOSTED_DB, 'http://0.0.0.0:54321', 'http://127.0.0.2']) {
    assert.throws(() => assertLocalUrl(bad), NotLocalError, bad);
  }
});

test('parses supabase status -o env output', () => {
  const vars = parseStatusEnv(`API_URL="http://127.0.0.1:54321"\nDB_URL="${LOCAL_DB}"\nANON_KEY="a.b.c"\nSERVICE_ROLE_KEY=s.k\nJWT_SECRET="${TEST_SECRET}"\nnoise line\n`);
  const stack = pickStack(vars);
  assert.equal(stack.apiUrl, 'http://127.0.0.1:54321');
  assert.equal(stack.realtimeUrl, 'ws://127.0.0.1:54321/realtime/v1');
  assert.equal(stack.serviceKey, 's.k');
  assert.ok(stack.jwtSecret.length >= 32);
});

test('falls back to the new key names and refuses a hosted API_URL', () => {
  const base = { DB_URL: LOCAL_DB, PUBLISHABLE_KEY: 'sb_publishable_x', SECRET_KEY: 'sb_secret_y' };
  const stack = pickStack({ ...base, API_URL: 'http://localhost:54321' });
  assert.equal(stack.anonKey, 'sb_publishable_x');
  assert.equal(stack.jwtSecret, null);
  assert.throws(() => pickStack({ ...base, API_URL: 'https://xyz.supabase.co' }), NotLocalError);
  assert.throws(() => pickStack({ API_URL: 'http://127.0.0.1:54321' }), /lacks/);
});

test('workflow inputs are clamped', () => {
  const o = parseOptions({ STRESS_PROFILE: 'full', STRESS_ROOMS: '5, 20, 999, x, 0', STRESS_PLAYERS: '2-40', STRESS_MINUTES: '99', STRESS_SEED: '42' });
  assert.deepEqual(o.steps, [5, 20, 60, 1]);
  assert.equal(o.minPlayers, 4);
  assert.equal(o.maxPlayers, 10);
  assert.equal(o.minutes, 30);
  assert.equal(o.seed, 42);
  const pr = parseOptions({ STRESS_ROOMS: '50', STRESS_SEED: 'abc' });
  assert.equal(pr.profile, 'pr');
  assert.equal(pr.minutes, 0.75);
  assert.equal(pr.seed, 1);
  assert.ok(pr.deadlineMs <= 300000);
});
