// Deadlock parsing on excerpts copied from CI run 51857902050's db.log.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { parseDeadlocks, normaliseStatement, groupByScenario, renderDeadlocks } from '../lib/deadlocks.js';

const P = '172.18.0.6 2026-12-25';
const PATCH = 'WITH pgrst_source AS (UPDATE "public"."players" SET "is_online" = "pgrst_body"."is_online", "last_seen_at" = "pgrst_body"."last_seen_at" FROM (SELECT $1 AS json_data) pgrst_payload, LATERAL (SELECT "is_online", "last_seen_at" FROM json_to_record(pgrst_payload.json_data) AS _("is_online" boolean, "last_seen_at" timestamp with time zone) ) pgrst_body  WHERE  "public"."players"."room_id" = $2 AND  "public"."players"."user_id" = $3 RETURNING 1) SELECT \'\' AS total_result_set';
const JOIN = 'WITH pgrst_source AS (SELECT pgrst_call.pgrst_scalar FROM (SELECT $1 AS json_data) pgrst_payload, LATERAL (SELECT "p_room_code", "p_username", "p_avatar_id" FROM json_to_record(pgrst_payload.json_data) AS _("p_room_code" text) LIMIT 1) pgrst_body , LATERAL (SELECT "public"."join_room"("p_room_code" := pgrst_body."p_room_code") pgrst_scalar) pgrst_call) SELECT null::bigint';

const LOG = [
  `${P} 22:33:26.462 UTC [414] authenticator@postgres STATEMENT:  ${PATCH}`,
  `${P} 22:33:27.476 UTC [418] authenticator@postgres ERROR:  deadlock detected`,
  `${P} 22:33:27.476 UTC [418] authenticator@postgres DETAIL:  Process 418 waits for ShareLock on transaction 1447; blocked by process 415.`,
  '\tProcess 415 waits for ShareLock on transaction 1448; blocked by process 418.',
  `\tProcess 418: ${PATCH}`,
  `\tProcess 415: ${PATCH}`,
  `${P} 22:33:27.476 UTC [418] authenticator@postgres HINT:  See server log for query details.`,
  `${P} 22:33:27.476 UTC [418] authenticator@postgres CONTEXT:  while locking tuple (0,14) in relation "rooms"`,
  '\tSQL statement "select r.status, r.max_players',
  '\t                                        from public.rooms r"',
  '\tPL/pgSQL function public.enforce_room_capacity() line 7 at SQL statement',
  `${P} 22:33:27.476 UTC [418] authenticator@postgres STATEMENT:  ${PATCH}`,
  // A three-process cycle (longer than grep -A6 can hold).
  `${P} 22:34:09.949 UTC [416] authenticator@postgres ERROR:  deadlock detected`,
  `${P} 22:34:09.949 UTC [416] authenticator@postgres DETAIL:  Process 416 waits for ShareLock on transaction 1759; blocked by process 524.`,
  '\tProcess 524 waits for ShareLock on transaction 1761; blocked by process 419.',
  '\tProcess 419 waits for AccessExclusiveLock on tuple (0,28) of relation 17945 of database 5; blocked by process 416.',
  `\tProcess 416: ${PATCH}`,
  `\tProcess 524: ${JOIN}`,
  `\tProcess 419: ${PATCH}`,
  `${P} 22:34:09.949 UTC [416] authenticator@postgres HINT:  See server log for query details.`,
  `${P} 22:34:09.949 UTC [416] authenticator@postgres CONTEXT:  while updating tuple (0,72) in relation "players"`,
  `${P} 22:34:09.949 UTC [416] authenticator@postgres STATEMENT:  ${PATCH}`,
].join('\n');

test('normalises PostgREST statements to short labels', () => {
  assert.equal(normaliseStatement(PATCH), 'PATCH players(is_online,last_seen_at)');
  assert.equal(normaliseStatement(JOIN), 'rpc join_room');
  assert.equal(normaliseStatement('INSERT INTO "public"."votes"("round_id") VALUES ($1) ON CONFLICT ("round_id") DO UPDATE'), 'POST votes (upsert)');
  assert.equal(normaliseStatement('select public.finalize_voting($1, $2)'), 'rpc finalize_voting');
});

test('parses both reports with edges, statements, trigger and relation', () => {
  const d = parseDeadlocks(LOG);
  assert.equal(d.length, 2);
  assert.equal(d[0].at, '2026-12-25T22:33:27.476Z');
  assert.deepEqual(d[0].edges.map((e) => [e.waiter, e.blocker]), [['418', '415'], ['415', '418']]);
  assert.equal(d[0].statements['415'], 'PATCH players(is_online,last_seen_at)');
  assert.deepEqual(d[0].functions, ['public.enforce_room_capacity']);
  assert.equal(d[0].relation, 'rooms');
  assert.match(d[0].signature, /^PATCH players\(is_online,last_seen_at\) \[in public\.enforce_room_capacity\] \[locking rooms\]$/);
  assert.equal(d[1].edges.length, 3);
  assert.equal(d[1].statements['524'], 'rpc join_room');
  assert.match(d[1].pairs[0], /PATCH players.* waits for rpc join_room \(ShareLock on transaction N\)/);
  assert.equal(d[1].relation, 'players');
});

test('groups by scenario window and renders a table', () => {
  const d = parseDeadlocks(LOG);
  const groups = groupByScenario(d, [
    { name: 'abuse: REST', startedAt: '2026-12-25T22:33:20.000Z', endedAt: '2026-12-25T22:33:30.000Z' },
    { name: 'race: leave/join loops', startedAt: '2026-12-25T22:34:00.000Z', endedAt: '2026-12-25T22:34:20.000Z' },
  ]);
  assert.deepEqual(groups.map((g) => [g.scenario, g.count]), [['abuse: REST', 1], ['race: leave/join loops', 1]]);
  const md = renderDeadlocks(groups);
  assert.match(md, /\| abuse: REST \| 1 \| PATCH players/);
  assert.match(renderDeadlocks([]), /No deadlock report/);
});
