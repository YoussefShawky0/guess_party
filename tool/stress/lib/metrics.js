// Numbers. Reported, never pass/fail (except 5xx, which the run treats as a failure).

export function percentile(sorted, p) {
  if (!sorted.length) return null;
  const idx = Math.min(sorted.length - 1, Math.max(0, Math.ceil((p / 100) * sorted.length) - 1));
  return sorted[idx];
}

export function summarize(values) {
  const sorted = [...values].sort((a, b) => a - b);
  return {
    n: sorted.length,
    p50: percentile(sorted, 50),
    p95: percentile(sorted, 95),
    p99: percentile(sorted, 99),
    max: sorted.length ? sorted[sorted.length - 1] : null,
  };
}

/** Maps a PostgREST/GoTrue request to a stable call label. */
export function labelFor(method, url) {
  const u = new URL(url);
  const rpc = /^\/rest\/v1\/rpc\/([\w]+)/.exec(u.pathname);
  if (rpc) return `rpc ${rpc[1]}`;
  const table = /^\/rest\/v1\/([\w]+)/.exec(u.pathname);
  if (table) return `${method} ${table[1]}`;
  const auth = /^\/auth\/v1\/([\w/]+)/.exec(u.pathname);
  if (auth) return `auth ${auth[1].replace(/\/[0-9a-f-]{36}.*/, '/:id')}`;
  return `${method} ${u.pathname}`;
}

const BUSINESS_STATES = new Set(['P0001', 'P0002']);
const BUSINESS_MESSAGE = /^[A-Z][A-Z0-9_]+$/;

/**
 * Splits an HTTP error body into SQLSTATE and message and decides whether it
 * is a server fault. PostgREST maps P0002 (no_data_found) to 500, but our RPCs
 * raise P0001/P0002 with an UPPER_SNAKE message as a business refusal
 * (ROOM_NOT_FOUND). Everything else at 500+ (XX000, 40P01 deadlock, 57014
 * timeout, 502/503/504, unparsable bodies) is a real fault.
 * kind: 'ok' | 'refusal' | 'refusal-as-5xx' | 'server'.
 */
export function classifyHttpError(status, text) {
  if (status < 400) return { kind: 'ok', code: null, sqlstate: null, message: null };
  let j = null;
  try {
    j = JSON.parse(text);
  } catch {
    j = null;
  }
  const sqlstate = typeof j?.code === 'string' ? j.code : null;
  const message = [j?.message, j?.error_code, j?.msg, j?.error].find((v) => typeof v === 'string') ?? null;
  const code = String(message ?? sqlstate ?? status).slice(0, 60);
  if (status < 500) return { kind: 'refusal', code, sqlstate, message };
  if (status === 500 && isBusinessRefusal(sqlstate, message)) {
    return { kind: 'refusal-as-5xx', code, sqlstate, message };
  }
  return { kind: 'server', code, sqlstate, message };
}

/** P0001/P0002 raised by our own RPCs with an UPPER_SNAKE message. */
export function isBusinessRefusal(sqlstate, message) {
  return BUSINESS_STATES.has(sqlstate) && BUSINESS_MESSAGE.test(message ?? '');
}

/** A supabase-js result that is a real server fault (not a refusal sent as 500). */
export function isServerFault(r) {
  if (!(r?.status >= 500)) return false;
  return !(r.status === 500 && isBusinessRefusal(r.error?.code, r.error?.message));
}

const MAX_SAMPLES = 20000;

export class Metrics {
  constructor() {
    this.calls = new Map(); // label -> {lat:[], errors: Map(code->n), status: Map}
    this.http5xx = [];
    this.refusals5xx = {}; // 'P0002->500' -> {n, byMessage, first}
    this.heartbeatEchoes = 0; // realtime players UPDATEs where only last_seen_at changed
    this.egressBytes = 0;
    this.rt = { total: 0, bytes: 0, byTable: {}, byRoom: new Map(), delays: [], stepDelays: [], dropped: 0 };
    this.channels = { subscribed: 0, failed: 0, failures: {} };
    this.samples = {}; // free-form gauges: name -> [values]
    this.stepMarks = [];
  }

  call(label, ms, status, errCode, bytes) {
    let c = this.calls.get(label);
    if (!c) this.calls.set(label, (c = { lat: [], n: 0, bytes: 0, errors: {}, statuses: {} }));
    c.n += 1;
    c.bytes += bytes ?? 0;
    if (c.lat.length < MAX_SAMPLES) c.lat.push(ms);
    c.statuses[status] = (c.statuses[status] ?? 0) + 1;
    if (errCode) c.errors[errCode] = (c.errors[errCode] ?? 0) + 1;
    this.egressBytes += bytes ?? 0;
  }

  /** A business refusal that PostgREST sent as HTTP 500 (not a server fault). */
  refusalAs5xx(evidence) {
    const k = `${evidence.sqlstate}->${evidence.status}`;
    const m = (this.refusals5xx[k] ??= { n: 0, byMessage: {}, first: evidence });
    m.n += 1;
    m.byMessage[evidence.message] = (m.byMessage[evidence.message] ?? 0) + 1;
  }

  serverError(evidence) {
    if (this.http5xx.length < 200) this.http5xx.push(evidence);
    else this.http5xx.overflow = (this.http5xx.overflow ?? 0) + 1;
  }

  realtime(roomKey, table, delayMs, bytes) {
    const rt = this.rt;
    rt.total += 1;
    rt.bytes += bytes;
    rt.byTable[table] = (rt.byTable[table] ?? 0) + 1;
    const key = roomKey ?? 'none';
    let room = rt.byRoom.get(key);
    if (!room) rt.byRoom.set(key, (room = { total: 0, byTable: {}, first: Date.now(), last: Date.now() }));
    room.total += 1;
    room.byTable[table] = (room.byTable[table] ?? 0) + 1;
    room.last = Date.now();
    if (Number.isFinite(delayMs) && rt.delays.length < MAX_SAMPLES) rt.delays.push(delayMs);
    // One in five, over the whole step: the capped list above only sees its start.
    if (Number.isFinite(delayMs) && rt.total % 5 === 0) rt.stepDelays.push(delayMs);
  }

  channel(ok, reason) {
    if (ok) this.channels.subscribed += 1;
    else {
      this.channels.failed += 1;
      const k = String(reason ?? 'unknown').slice(0, 80);
      this.channels.failures[k] = (this.channels.failures[k] ?? 0) + 1;
    }
  }

  gauge(name, value) {
    (this.samples[name] ??= []).push(value);
  }

  snapshot() {
    return {
      calls: this.calls.size,
      realtime: this.rt.total,
      egress: this.egressBytes,
      rtBytes: this.rt.bytes,
    };
  }

  toJSON() {
    const calls = {};
    for (const [label, c] of [...this.calls].sort()) {
      calls[label] = { n: c.n, bytes: c.bytes, ...summarize(c.lat), statuses: c.statuses, errors: c.errors };
    }
    const byRoom = {};
    for (const [k, v] of this.rt.byRoom) {
      const minutes = Math.max(1 / 60, (v.last - v.first) / 60000);
      byRoom[k] = { total: v.total, perMinute: +(v.total / minutes).toFixed(1), byTable: v.byTable };
    }
    return {
      calls,
      http5xx: this.http5xx,
      refusals5xx: this.refusals5xx,
      heartbeatEchoes: this.heartbeatEchoes,
      egressBytes: this.egressBytes,
      realtime: {
        total: this.rt.total,
        bytes: this.rt.bytes,
        byTable: this.rt.byTable,
        delayMs: summarize(this.rt.delays),
        byRoom,
      },
      channels: this.channels,
      gauges: Object.fromEntries(
        Object.entries(this.samples).map(([k, v]) => [k, { ...summarize(v), last: v[v.length - 1] }]),
      ),
      steps: this.stepMarks,
    };
  }
}
