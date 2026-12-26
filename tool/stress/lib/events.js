// Pure helpers about realtime events and HTTP traffic (no client state).
import { gate } from './gate.js';
import { assertLocalUrl } from './env.js';
import { labelFor, classifyHttpError } from './metrics.js';

/**
 * True when two copies of a players row differ in last_seen_at and nothing
 * else. An unchanged row is NOT a heartbeat: finalize_voting rewrites every
 * participant's row (score + 0 for most), which Realtime still sends.
 */
export function isHeartbeatOnly(prev, next) {
  if (JSON.stringify(prev.last_seen_at) === JSON.stringify(next.last_seen_at)) return false;
  const keys = new Set([...Object.keys(prev), ...Object.keys(next)]);
  keys.delete('last_seen_at');
  for (const k of keys) if (JSON.stringify(prev[k]) !== JSON.stringify(next[k])) return false;
  return true;
}

/** Canary matchers: events that still reach a client after 20261229000000. */
export const roomUpdated = (roomId, status) => (p) =>
  p.table === 'rooms' && p.eventType === 'UPDATE' && p.new?.id === roomId && (!status || p.new?.status === status);
export const playerArrived = (roomId, userId) => (p) =>
  p.table === 'players' && p.new?.room_id === roomId && p.new?.user_id === userId && p.eventType !== 'DELETE';

// The local gateway has one worker with a fixed number of sockets, shared with
// the open Realtime connections. Waiting here is not counted as server time.
const inFlight = gate(200);

/** fetch for supabase-js: localhost guard on every URL, call metrics, 5xx triage. */
export function countingFetch(ctx) {
  return async (input, init = {}) => {
    const url = typeof input === 'string' ? input : input.url;
    assertLocalUrl(url, 'request URL');
    const method = String(init.method || input.method || 'GET').toUpperCase();
    const label = labelFor(method, url);
    let t0 = 0;
    let res;
    let buf;
    let ms = 0;
    try {
      await inFlight(async () => {
        t0 = performance.now();
        res = await fetch(input, init);
        buf = await res.arrayBuffer();
        ms = performance.now() - t0;
      });
    } catch (error) {
      const reason = error?.cause?.code ?? error?.name ?? 'unknown';
      ctx.metrics.call(label, performance.now() - t0, 0, `NETWORK_${reason}`, 0);
      throw error;
    }
    let code = null;
    if (res.status >= 400) {
      const text = Buffer.from(buf).toString('utf8');
      const c = classifyHttpError(res.status, text);
      code = c.code;
      const evidence = { label, status: res.status, code, sqlstate: c.sqlstate, message: c.message, scenario: ctx.findings.scenario };
      if (c.kind === 'refusal-as-5xx') ctx.metrics.refusalAs5xx(evidence);
      else if (c.kind === 'server') ctx.metrics.serverError({ ...evidence, body: text.slice(0, 400) });
    }
    ctx.metrics.call(label, ms, res.status, code, buf.byteLength);
    const empty = buf.byteLength === 0 || res.status === 204 || res.status === 304;
    return new Response(empty ? null : buf, { status: res.status, statusText: res.statusText, headers: res.headers });
  };
}
