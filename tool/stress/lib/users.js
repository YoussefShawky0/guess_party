// Accounts. Users are created with the local service key (admin API, not
// rate limited). Sessions come from one of three paths, recorded in the
// results: 'mint' (HS256 with the local JWT secret), 'password' (GoTrue
// sign-in, slow because of its rate limit). A small sample always goes
// through real GoTrue sign-in (anonymous and password) to prove that path.
import { makeClient, Bot } from './bot.js';
import { mintAccessToken } from './jwt.js';
import { assertLocalUrl } from './env.js';
import { gate } from './gate.js';

// The local auth server opens a database connection per sign-up with no pool
// limit, so rooms signing up together would eat every connection. One queue
// for all rooms: sign-ups are setup here, not what is being measured.
const signUp = gate(8);

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let counter = 0;

export async function pool(items, size, fn) {
  const out = new Array(items.length);
  let i = 0;
  const workers = Array.from({ length: Math.min(size, items.length) }, async () => {
    while (i < items.length) {
      const idx = i++;
      out[idx] = await fn(items[idx], idx);
    }
  });
  await Promise.all(workers);
  return out;
}

function metadata(name) {
  // Same keys as AuthApiClient._metadata in the app.
  return { display_name: name, username: name, is_guest: false };
}

async function signInPassword(ctx, email, password) {
  for (let attempt = 0; attempt < 8; attempt++) {
    const c = makeClient(ctx, null);
    const { data, error } = await c.auth.signInWithPassword({ email, password });
    if (!error) return data.session.access_token;
    if (!/rate|429|too many/i.test(error.message ?? '')) throw error;
    await sleep(15000);
  }
  throw new Error('password sign-in stayed rate limited');
}

/** Creates [n] users and returns Bots. name(i) gives the display name. */
export async function makeBots(ctx, n, { prefix = 'u', name } = {}) {
  const admin = ctx.admin;
  const seed = ctx.opts.seed;
  const specs = Array.from({ length: n }, (_, i) => {
    counter += 1;
    const display = (name ? name(i) : `${prefix}${counter}`).slice(0, 20);
    return { email: `stress-${seed}-${counter}@example.com`, password: `pw-${seed}-${counter}-x`, display };
  });
  const users = await pool(specs, 8, async (s) => {
    const { data, error } = await signUp(() => admin.auth.admin.createUser({
      email: s.email,
      password: s.password,
      email_confirm: true,
      user_metadata: metadata(s.display),
    }));
    if (error) throw new Error(`admin.createUser failed: ${error.message}`);
    const id = data.user.id;
    const token =
      ctx.tokenMode === 'mint'
        ? mintAccessToken({ secret: ctx.stack.jwtSecret, userId: id, email: s.email, metadata: metadata(s.display) })
        : await signInPassword(ctx, s.email, s.password);
    return { id, email: s.email, password: s.password, name: s.display, token, via: ctx.tokenMode };
  });
  return users.map((u) => new Bot(ctx, u));
}

/** Waits for kong/auth/rest to answer. */
export async function waitForStack(ctx, timeoutMs = 90000) {
  const end = Date.now() + timeoutMs;
  const urls = [`${ctx.stack.apiUrl}/auth/v1/health`, `${ctx.stack.apiUrl}/rest/v1/`];
  for (const u of urls) assertLocalUrl(u, 'health URL');
  while (Date.now() < end) {
    try {
      const results = await Promise.all(urls.map((u) => fetch(u, { headers: { apikey: ctx.stack.anonKey } })));
      if (results.every((r) => r.status < 500)) return true;
    } catch {
      // not up yet
    }
    await sleep(2000);
  }
  throw new Error('local stack did not become healthy');
}

/**
 * Chooses the token path and proves the real sign-in path with a sample.
 * Returns a report object stored in the results.
 */
export async function chooseAuthPath(ctx) {
  const report = { tokenMode: null, realSample: { anonymous: 0, password: 0, errors: [] } };
  // Real anonymous sign-in, exactly like a guest in the app.
  for (let i = 0; i < 3; i++) {
    const c = makeClient(ctx, null);
    const { data, error } = await c.auth.signInAnonymously({ options: { data: metadata(`guest${i}`) } });
    if (error) report.realSample.errors.push(`anonymous: ${error.message}`);
    else {
      const bot = new Bot(ctx, { id: data.user.id, name: `guest${i}`, token: data.session.access_token });
      const r = await bot.rpc('get_friends_overview');
      if (r.error) report.realSample.errors.push(`anonymous token rejected by PostgREST: ${r.code}`);
      else report.realSample.anonymous += 1;
    }
  }
  // GoTrue's sign-in limits cannot carry hundreds of clients, so without a
  // working minted token the run stops here with a clear reason instead of
  // crawling into its deadline.
  if (!ctx.stack.jwtSecret) {
    throw new Error(`supabase status printed no JWT_SECRET (variables: ${ctx.stack.variableNames.join(', ')}); cannot create sessions at scale`);
  }
  ctx.tokenMode = 'mint';
  const [probe] = await makeBots(ctx, 1, { prefix: 'probe' });
  const r = await probe.rpc('get_friends_overview');
  if (r.error) {
    throw new Error(`a token signed with the local JWT_SECRET was refused by PostgREST (${r.status} ${r.code}); the stack may use asymmetric signing keys`);
  }
  // Realtime must accept it too.
  const rt = await probe.subscribe('probe_auth', [{ table: 'players', filter: `user_id=eq.${probe.userId}` }]);
  await probe.close();
  if (!rt.ok) throw new Error(`realtime refused a minted token: ${rt.reason}`);
  // Real password sign-in for a couple of admin-created users.
  const saved = ctx.tokenMode;
  ctx.tokenMode = 'password';
  try {
    const sample = await makeBots(ctx, 2, { prefix: 'pw' });
    for (const b of sample) {
      const r = await b.rpc('get_friends_overview');
      if (r.error) report.realSample.errors.push(`password token rejected: ${r.code}`);
      else report.realSample.password += 1;
    }
  } catch (error) {
    report.realSample.errors.push(`password: ${error.message}`);
  }
  ctx.tokenMode = saved;
  report.tokenMode = ctx.tokenMode;
  return report;
}

export function makeAnonBot(ctx) {
  return new Bot(ctx, null);
}
