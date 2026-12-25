// Stack discovery and the localhost guard. Every URL the harness touches
// passes assertLocalUrl first; nothing reads a generic SUPABASE_URL.
import { readFileSync } from 'node:fs';

const LOCAL_HOSTS = new Set(['127.0.0.1', 'localhost']);
const WEB_PROTOCOLS = new Set(['http:', 'https:', 'ws:', 'wss:']);
const DB_PROTOCOLS = new Set(['postgres:', 'postgresql:']);

export class NotLocalError extends Error {}

/** Throws unless [raw] is an http(s)/ws(s)/postgres URL on 127.0.0.1 or localhost. */
export function assertLocalUrl(raw, label = 'url') {
  let url;
  try {
    url = new URL(String(raw));
  } catch {
    throw new NotLocalError(`${label}: not a valid URL`);
  }
  const isDb = DB_PROTOCOLS.has(url.protocol);
  if (!isDb && !WEB_PROTOCOLS.has(url.protocol)) {
    throw new NotLocalError(`${label}: protocol ${url.protocol} refused`);
  }
  if (!LOCAL_HOSTS.has(url.hostname)) {
    throw new NotLocalError(
      `${label}: host "${url.hostname}" refused; the harness runs only against 127.0.0.1 or localhost`,
    );
  }
  // Credentials in a web URL are never needed and are a classic spoofing trick.
  if (!isDb && (url.username || url.password)) {
    throw new NotLocalError(`${label}: credentials in a web URL refused`);
  }
  return url;
}

/** Parses `supabase status -o env` output: KEY="value" or KEY=value lines. */
export function parseStatusEnv(text) {
  const vars = {};
  for (const line of String(text).split(/\r?\n/)) {
    const m = /^\s*(?:export\s+)?([A-Z0-9_]+)\s*=\s*(.*)\s*$/.exec(line);
    if (!m) continue;
    let value = m[2];
    if (/^".*"$/.test(value) || /^'.*'$/.test(value)) value = value.slice(1, -1);
    vars[m[1]] = value;
  }
  return vars;
}

/** Picks the stack from status variables, with fallbacks for CLI naming changes. */
export function pickStack(vars) {
  const apiUrl = vars.API_URL;
  const dbUrl = vars.DB_URL;
  const anonKey = vars.ANON_KEY || vars.PUBLISHABLE_KEY;
  const serviceKey = vars.SERVICE_ROLE_KEY || vars.SECRET_KEY;
  const jwtSecret = vars.JWT_SECRET || null;
  const missing = [];
  if (!apiUrl) missing.push('API_URL');
  if (!dbUrl) missing.push('DB_URL');
  if (!anonKey) missing.push('ANON_KEY/PUBLISHABLE_KEY');
  if (!serviceKey) missing.push('SERVICE_ROLE_KEY/SECRET_KEY');
  if (missing.length) {
    throw new Error(`supabase status output lacks ${missing.join(', ')}`);
  }
  const api = assertLocalUrl(apiUrl, 'API_URL');
  assertLocalUrl(dbUrl, 'DB_URL');
  const realtimeUrl = `${api.protocol === 'https:' ? 'wss:' : 'ws:'}//${api.host}/realtime/v1`;
  assertLocalUrl(realtimeUrl, 'realtime URL');
  return {
    apiUrl: api.origin,
    dbUrl,
    realtimeUrl,
    anonKey,
    serviceKey,
    jwtSecret,
    variableNames: Object.keys(vars).sort(),
  };
}

export function loadStack(path) {
  if (!path) throw new Error('STRESS_STACK_ENV is not set (path to `supabase status -o env` output)');
  return pickStack(parseStatusEnv(readFileSync(path, 'utf8')));
}

const clamp = (n, lo, hi) => Math.min(hi, Math.max(lo, n));

function intOr(raw, fallback) {
  const n = Number.parseInt(String(raw ?? '').trim(), 10);
  return Number.isFinite(n) ? n : fallback;
}

/** Workflow inputs arrive as untrusted strings; clamp everything. */
export function parseOptions(env) {
  const pr = (env.STRESS_PROFILE || 'pr') !== 'full';
  const steps = String(env.STRESS_ROOMS || (pr ? '2,5' : '5,20,40'))
    .split(',')
    .map((s) => intOr(s, NaN))
    .filter(Number.isFinite)
    .map((n) => clamp(n, 1, 60))
    .slice(0, 6);
  const [pLo, pHi] = String(env.STRESS_PLAYERS || (pr ? '4-6' : '4-10'))
    .split('-')
    .map((s) => intOr(s, NaN));
  const minPlayers = clamp(Number.isFinite(pLo) ? pLo : 4, 4, 10);
  const maxPlayers = clamp(Number.isFinite(pHi) ? pHi : minPlayers, minPlayers, 10);
  // Pull requests: 45 s of play per step (a few whole games with heartbeats).
  const minutes = pr ? 0.75 : clamp(intOr(env.STRESS_MINUTES, 2), 1, 30);
  const seed = intOr(env.STRESS_SEED, 1) >>> 0;
  return {
    profile: pr ? 'pr' : 'full',
    steps: steps.length ? steps : [2],
    minPlayers,
    maxPlayers,
    minutes,
    seed,
    raceReps: pr ? 1 : clamp(intOr(env.STRESS_RACE_REPS, 10), 1, 50),
    // Hard stop for the whole run, kept below the job timeout.
    deadlineMs: (pr ? 270 : clamp(intOr(env.STRESS_DEADLINE_MIN, 50), 5, 110) * 60) * 1000,
    outDir: env.STRESS_OUT || 'stress-results',
  };
}
