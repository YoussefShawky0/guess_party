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

const MAX_SAMPLES = 20000;

export class Metrics {
  constructor() {
    this.calls = new Map(); // label -> {lat:[], errors: Map(code->n), status: Map}
    this.http5xx = [];
    this.egressBytes = 0;
    this.rt = { total: 0, bytes: 0, byTable: {}, byRoom: new Map(), delays: [], dropped: 0 };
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
