#!/usr/bin/env node
// Guess Party server stress and attack harness. Runs ONLY against a local,
// throwaway Supabase stack (see README.md). Exit code 1 when any check fails.
import { mkdirSync, writeFileSync } from 'node:fs';
import { execFile } from 'node:child_process';
import { parseDeadlocks } from './lib/deadlocks.js';
import { join } from 'node:path';
import { loadStack, parseOptions } from './lib/env.js';
import { Findings } from './lib/findings.js';
import { Metrics } from './lib/metrics.js';
import { LeakLog, makeCatalog } from './lib/leaks.js';
import { openDb, dbStats, loadCatalog, connectionsByRole } from './lib/db.js';
import { makeClient } from './lib/bot.js';
import { waitForStack, chooseAuthPath } from './lib/users.js';
import { checkInvariants } from './lib/invariants.js';
import { judgeLeaks, judgeLateVotes } from './lib/verdicts.js';
import { renderMarkdown } from './lib/report.js';
import { rngFor } from './lib/rng.js';
import { gamesScenario } from './scenarios/games.js';
import { gameRaces } from './scenarios/races-game.js';
import { roomRaces } from './scenarios/races-room.js';
import { socialRaces } from './scenarios/races-social.js';
import { limitChecks } from './scenarios/limits.js';
import { abuseRpc } from './scenarios/abuse-rpc.js';
import { abuseRest } from './scenarios/abuse-rest.js';
import { abuseRealtime } from './scenarios/abuse-realtime.js';

const NOT_COVERED = [
  'Hosted-server speed, network distance and mobile radios: this runs on one GitHub runner.',
  "The server's own random() (imposter, word, room code) is not seeded; only the harness's choices are.",
  'Shared-Device (local) mode gameplay beyond refusals of local-only RPCs in online rooms.',
  'App UI timing, background/resume transitions and Flutter retry/backoff behaviour (modelled, not executed).',
  'Most users get access tokens minted with the local JWT secret (GoTrue sign-in is rate limited); a small sample uses real anonymous and password sign-in.',
  'Supabase plan enforcement (quotas are estimated from counts; the local stack does not bill or throttle like the hosted plan).',
  'Storage, edge functions and email (excluded from the stack).',
  'Rounds driven by the timer (bots advance and finalize early; the timer path is the same RPC with reason host_skip/timer).',
  'Realtime leak rules on rounds and votes (R1, R2, D2): since 20261229000000 those tables are not published, so the rules can only fire if they are re-added (checked: "Tables no app listens to are still in supabase_realtime").',
];

function scenarioList(opts) {
  const reps = opts.raceReps;
  const races = [...gameRaces, ...roomRaces, ...socialRaces].map((r) => ({ name: r.name, reps, run: r.run }));
  return [
    { name: 'abuse: RPCs', reps: 1, run: abuseRpc },
    { name: 'abuse: direct REST and GraphQL', reps: 1, run: abuseRest },
    { name: 'abuse: realtime', reps: 1, run: abuseRealtime },
    { name: 'games: load steps', reps: 1, run: gamesScenario },
    ...limitChecks.map((c) => ({ name: c.name, reps: 1, run: c.run })),
    ...races,
  ];
}

/** The db container's log since [sinceMs] (runner-local docker), or null when unreadable. */
function dbLogSince(sinceMs) {
  const container = process.env.STRESS_DB_CONTAINER || 'supabase_db_guess_party';
  return new Promise((resolve) => {
    execFile('docker', ['logs', '--since', new Date(sinceMs - 2000).toISOString(), container],
      { timeout: 15000, maxBuffer: 128 * 1024 * 1024 },
      (error, stdout, stderr) => resolve(error && !stdout && !stderr ? null : `${stdout}\n${stderr}`));
  });
}

/** Who blocked whom in the deadlocks of this step, grouped by statement pair. */
async function blockedPairs(ctx) {
  const log = await dbLogSince(ctx.stepStartedAt);
  if (log === null) return { whoBlockedWhom: 'database log not readable from the harness (docker logs failed)' };
  const groups = new Map();
  for (const d of parseDeadlocks(log)) {
    const g = groups.get(d.signature) ?? { count: 0, statements: d.signature, example: d.pairs };
    g.count += 1;
    groups.set(d.signature, g);
  }
  return { whoBlockedWhom: [...groups.values()] };
}

async function afterStep(ctx, label) {
  const f = ctx.findings;
  await judgeLateVotes(ctx, label);
  await judgeLeaks(ctx, label);
  await checkInvariants(ctx, label);
  const stats = await dbStats(ctx.db);
  const deadlocks = stats.deadlocks - ctx.lastDeadlocks;
  ctx.lastDeadlocks = stats.deadlocks;
  f.checks += 1;
  if (deadlocks > 0) {
    f.fail('Deadlock detected in the database', { step: label, deadlocks, ...await blockedPairs(ctx),
      note: 'pairs parsed from the database log for this step; the whole run is grouped in "Deadlocks: who blocked whom"' }, { key: `deadlock-${label}` });
  }
  ctx.stepStartedAt = Date.now();
  const fresh = ctx.metrics.http5xx.slice(ctx.seen5xx);
  ctx.seen5xx = ctx.metrics.http5xx.length;
  f.checks += 1;
  for (const e of fresh) f.fail(`HTTP ${e.status} from ${e.label}`, { step: label, ...e }, { scenario: e.scenario, key: `5xx-${e.label}-${e.sqlstate ?? e.code}` });
}

function withTimeout(promise, ms, label) {
  let t;
  const timer = new Promise((_, reject) => {
    t = setTimeout(() => reject(new Error(`TIMEOUT: ${label} did not finish in ${Math.round(ms / 1000)} s`)), ms);
  });
  return Promise.race([promise, timer]).finally(() => clearTimeout(t));
}

function writeOutputs(ctx, started) {
  mkdirSync(ctx.opts.outDir, { recursive: true });
  const res = {
    passed: !ctx.findings.failed,
    options: ctx.opts,
    stack: { apiUrl: ctx.stack.apiUrl, statusVariables: ctx.stack.variableNames },
    auth: ctx.results.auth,
    seconds: Math.round((Date.now() - started) / 1000),
    checks: ctx.findings.checks,
    scenarios: ctx.scenarioResults,
    findings: ctx.findings.items,
    leakScan: { inspected: ctx.leaks.inspected, keyOnlyDeletes: ctx.leaks.keyOnlyDeletes, ruleHits: ctx.leaks.counts },
    steps: ctx.results.steps,
    capacity: ctx.results.capacity,
    numbers: { ...ctx.results.numbers, counters: ctx.counters },
    metrics: ctx.metrics.toJSON(),
    notCovered: NOT_COVERED,
  };
  writeFileSync(join(ctx.opts.outDir, 'results.json'), JSON.stringify(res, null, 2));
  writeFileSync(join(ctx.opts.outDir, 'summary.md'), renderMarkdown(res));
  return res;
}

async function main() {
  const started = Date.now();
  const opts = parseOptions(process.env);
  const stack = loadStack(process.env.STRESS_STACK_ENV); // refuses anything but 127.0.0.1/localhost
  const findings = new Findings(opts.seed);
  const ctx = {
    opts, stack, findings, metrics: new Metrics(), leaks: new LeakLog(), truth: new Map(), voteSnapshots: new Map(),
    deletedRooms: new Set(), expectations: { cups: new Map() }, counters: {}, results: { numbers: {}, steps: [] },
    scenarioResults: [], seen5xx: 0, deadlineAt: started + opts.deadlineMs, stepStartedAt: started,
  };
  ctx.afterStep = (label) => afterStep(ctx, label);
  ctx.db = openDb(stack);
  ctx.admin = makeClient(ctx, null, 'service');
  const hardStop = setTimeout(() => {
    findings.fail('Run exceeded its hard deadline (a scenario hung)', { scenario: findings.scenario });
    writeOutputs(ctx, started);
    process.exit(1);
  }, opts.deadlineMs + 60000);
  hardStop.unref();
  try {
    await waitForStack(ctx);
    const characters = await loadCatalog(ctx.db);
    ctx.catalog = makeCatalog(characters);
    const perCategory = {};
    for (const c of characters) perCategory[c.category] = (perCategory[c.category] ?? 0) + 1;
    ctx.categories = Object.entries(perCategory).filter(([, n]) => n >= 4).map(([key, words]) => ({ key, words }));
    if (!ctx.categories.length) throw new Error('no category with at least 4 active words (seed.sql not applied?)');
    ctx.lastDeadlocks = (await dbStats(ctx.db)).deadlocks;
    ctx.results.auth = await chooseAuthPath(ctx);
    if (ctx.results.auth.realSample.errors.length) findings.info('Real GoTrue sign-in sample had errors', ctx.results.auth.realSample);
    const before = await dbStats(ctx.db);
    for (const sc of scenarioList(opts)) {
      findings.scenario = sc.name;
      const t0 = Date.now();
      const left = ctx.deadlineAt - Date.now();
      if (left < 20000) {
        ctx.scenarioResults.push({ name: sc.name, result: 'skipped (deadline)', seconds: 0 });
        findings.warn('Scenario skipped: run deadline', sc.name, { key: `skip-${sc.name}` });
        continue;
      }
      let result = 'pass';
      let note = '';
      const failsBefore = findings.bySeverity('fail').length;
      for (let rep = 0; rep < sc.reps; rep++) {
        try {
          const out = await withTimeout(sc.run(ctx, rngFor(opts.seed, `${sc.name}#${rep}`), rep), Math.max(15000, ctx.deadlineAt - Date.now()), sc.name);
          if (typeof out === 'string') note = out;
        } catch (error) {
          findings.fail(`Scenario crashed: ${sc.name}`, { rep, step: error.step, code: error.code, message: String(error.message), extra: error.extra, stack: String(error.stack ?? '').slice(0, 1200) }, { key: `crash-${sc.name}-${error.step}-${error.code}` });
        }
        if (Date.now() > ctx.deadlineAt - 20000) break;
      }
      try {
        await ctx.afterStep(sc.name);
      } catch (error) {
        findings.fail('Invariant pass crashed', String(error.stack ?? error));
      }
      if (findings.bySeverity('fail').length > failsBefore) result = 'FAIL';
      // The time window lets deadlocks.js put each db.log deadlock in its scenario.
      ctx.scenarioResults.push({ name: sc.name, result, seconds: (Date.now() - t0) / 1000, note,
        startedAt: new Date(t0).toISOString(), endedAt: new Date().toISOString() });
    }
    const after = await dbStats(ctx.db);
    ctx.results.numbers.database = { bytesBefore: before.dbBytes, bytesAfter: after.dbBytes, tableBytesAfter: after.tableBytes };
    ctx.results.numbers.connectionsAtEnd = await connectionsByRole(ctx.db);
    const mapped = Object.entries(ctx.metrics.refusals5xx);
    if (mapped.length) {
      findings.warn('PostgREST sends business refusals (P0001/P0002 with an UPPER_SNAKE message) as HTTP 500; counted as refusals, not server faults', Object.fromEntries(
        mapped.map(([k, m]) => [k, { n: m.n, byMessage: m.byMessage, first: { label: m.first.label, message: m.first.message, scenario: m.first.scenario } }]),
      ), { key: 'refusal-as-500' });
    }
    if (ctx.counters.cupRoomLocked) {
      findings.warn('set_room_cup refused with CUP_ROOM_LOCKED while heartbeats ran (the host must tap again)', { refusals: ctx.counters.cupRoomLocked });
    }
  } catch (error) {
    findings.fail('Harness setup failed', String(error.stack ?? error));
  } finally {
    clearTimeout(hardStop);
  }
  const res = writeOutputs(ctx, started);
  await ctx.db.end().catch(() => {});
  process.stdout.write(`${res.passed ? 'PASS' : 'FAIL'}: ${res.checks} checks, ${ctx.findings.bySeverity('fail').length} failures. Results in ${opts.outDir}\n`);
  for (const f of ctx.findings.bySeverity('fail')) process.stdout.write(`  FAIL [${f.scenario}] ${f.title} (seed ${f.seed})\n`);
  process.exit(res.passed ? 0 : 1);
}

main().catch((error) => {
  process.stderr.write(`${error.stack ?? error}\n`);
  process.exit(2);
});
