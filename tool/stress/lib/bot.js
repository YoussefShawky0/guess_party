// One signed-in device. makeClient() is the only place a Supabase client is
// created, and every request it sends passes the localhost guard.
import { createClient } from '@supabase/supabase-js';
import { assertLocalUrl } from './env.js';
import { labelFor } from './metrics.js';
import { inspectPayload } from './leaks.js';

const SUBSCRIBE_TIMEOUT_MS = 20000;

function countingFetch(ctx) {
  return async (input, init = {}) => {
    const url = typeof input === 'string' ? input : input.url;
    assertLocalUrl(url, 'request URL');
    const method = String(init.method || input.method || 'GET').toUpperCase();
    const label = labelFor(method, url);
    const t0 = performance.now();
    let res;
    try {
      res = await fetch(input, init);
    } catch (error) {
      ctx.metrics.call(label, performance.now() - t0, 0, 'NETWORK', 0);
      throw error;
    }
    const buf = await res.arrayBuffer();
    const ms = performance.now() - t0;
    let code = null;
    if (res.status >= 400) {
      const text = Buffer.from(buf).toString('utf8');
      try {
        const j = JSON.parse(text);
        code = j.message || j.code || j.error_code || j.msg;
      } catch {
        code = null;
      }
      code = String(code ?? res.status).slice(0, 60);
      if (res.status >= 500) {
        ctx.metrics.serverError({ label, status: res.status, code, scenario: ctx.findings.scenario, body: text.slice(0, 400) });
      }
    }
    ctx.metrics.call(label, ms, res.status, code, buf.byteLength);
    const empty = buf.byteLength === 0 || res.status === 204 || res.status === 304;
    return new Response(empty ? null : buf, { status: res.status, statusText: res.statusText, headers: res.headers });
  };
}

/** token: user access token; null = no login (anon key only); role 'service' = service key. */
export function makeClient(ctx, token, role = 'user') {
  assertLocalUrl(ctx.stack.apiUrl, 'API_URL');
  assertLocalUrl(ctx.stack.realtimeUrl, 'realtime URL');
  const key = role === 'service' ? ctx.stack.serviceKey : ctx.stack.anonKey;
  const options = {
    auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false },
    global: { fetch: countingFetch(ctx) },
  };
  if (token) options.accessToken = async () => token;
  return createClient(ctx.stack.apiUrl, key, options);
}

export class Bot {
  constructor(ctx, user) {
    this.ctx = ctx;
    this.user = user;
    this.userId = user?.id ?? null;
    this.name = user?.name ?? 'anon';
    this.client = makeClient(ctx, user?.token ?? null);
    this.playerIds = new Set();
    this.roomIds = new Set();
    this.roundIds = new Set();
    this.channels = [];
    this.timers = [];
    this.roomId = null;
    this.playerId = null;
    this.canaryWaiters = [];
    this.received = 0;
    this.heartbeats = 0;
    this.listeners = [];
  }

  /** PostgREST rpc. Returns {data, error, status, code}. */
  async rpc(name, params = {}) {
    const { data, error, status } = await this.client.rpc(name, params);
    return { data, error, status, code: error ? error.message || error.code : null };
  }

  from(table) {
    return this.client.from(table);
  }

  enterRoom(roomId, playerId) {
    this.roomId = roomId;
    this.playerId = playerId;
    this.roomIds.add(roomId);
    if (playerId) this.playerIds.add(playerId);
    this.ctx.findings.ownRoom(roomId);
  }

  enterRound(roundId) {
    this.roundIds.add(roundId);
  }

  onPayload(fn) {
    this.listeners.push(fn);
  }

  #receive(table, payload, handler) {
    const ctx = this.ctx;
    this.received += 1;
    const receivedAt = Date.now();
    const full = { ...payload, table: payload.table ?? table };
    const result = inspectPayload(this, full, ctx.catalog, receivedAt);
    const receiver = { userId: this.userId, name: this.name, scenario: ctx.findings.scenario };
    ctx.leaks.record(receiver, result);
    for (const hit of result.immediate) {
      ctx.findings.fail(`Realtime leak ${hit.rule}: ${hit.detail}`, { receiver, table, hit }, { key: `leak-${hit.rule}-${table}` });
    }
    const commit = Date.parse(payload.commit_timestamp ?? '');
    ctx.metrics.realtime(this.roomId, full.table, receivedAt - commit, JSON.stringify(payload).length);
    if (full.table === 'players' && payload.new?.user_id === this.userId) {
      for (const w of this.canaryWaiters.splice(0)) w(true);
    }
    for (const fn of this.listeners) fn(full);
    if (handler) {
      try {
        handler(full);
      } catch (error) {
        ctx.findings.warn('App-like handler threw', String(error?.stack ?? error), { key: 'handler-threw' });
      }
    }
  }

  /** Joins one channel; resolves {ok, reason} once SUBSCRIBED or failed. */
  subscribe(topic, bindings, { broadcast = false } = {}) {
    const ctx = this.ctx;
    const channel = this.client.channel(topic, broadcast ? { config: { broadcast: { self: false } } } : undefined);
    for (const b of bindings) {
      channel.on(
        'postgres_changes',
        { event: b.event ?? '*', schema: 'public', table: b.table, ...(b.filter ? { filter: b.filter } : {}) },
        (payload) => this.#receive(b.table, payload, b.handler),
      );
    }
    if (broadcast) {
      channel.on('broadcast', { event: '*' }, () => {
        this.broadcastsReceived = (this.broadcastsReceived ?? 0) + 1;
      });
    }
    this.channels.push(channel);
    return new Promise((resolve) => {
      let done = false;
      const finish = (ok, reason) => {
        if (done) return;
        done = true;
        clearTimeout(timer);
        ctx.metrics.channel(ok, reason);
        resolve({ ok, reason, channel });
      };
      const timer = setTimeout(() => finish(false, 'SUBSCRIBE_TIMEOUT'), SUBSCRIBE_TIMEOUT_MS);
      channel.subscribe((status, err) => {
        if (status === 'SUBSCRIBED') finish(true);
        else if (status === 'CHANNEL_ERROR' || status === 'TIMED_OUT' || status === 'CLOSED') {
          finish(false, `${status}${err?.message ? `: ${err.message}` : ''}`);
        }
      });
    });
  }

  /** Dart `.stream(primaryKey).eq(column, value)`: initial select + one '*' channel. */
  async appStream(table, column, value, handler) {
    await this.from(table).select('*').eq(column, value);
    // realtime-js reuses a channel with the same topic, so topics must be unique.
    this.topicSeq = (this.topicSeq ?? 0) + 1;
    return this.subscribe(`${table}:${column}=eq.${value}:${this.topicSeq}`, [
      { table, filter: `${column}=eq.${value}`, handler },
    ]);
  }

  async removeChannel(channel) {
    this.channels = this.channels.filter((c) => c !== channel);
    try {
      await this.client.removeChannel(channel);
    } catch {
      // closing a broken channel is best effort
    }
  }

  /** Waits for this bot's own players row to arrive by realtime. */
  canary(timeoutMs = 15000) {
    return new Promise((resolve) => {
      const t = setTimeout(() => resolve(false), timeoutMs);
      this.canaryWaiters.push((v) => {
        clearTimeout(t);
        resolve(v);
      });
    });
  }

  /** The app's presence write (game: by room+user; lobby: by id; same row). */
  async setPresence(isOnline) {
    if (!this.roomId) return null;
    const { error, status } = await this.from('players')
      .update({ is_online: isOnline, last_seen_at: new Date().toISOString() })
      .eq('room_id', this.roomId)
      .eq('user_id', this.userId);
    if (isOnline) this.heartbeats += 1;
    return { error, status };
  }

  /** Heartbeat every 25 s plus stale cleanup (90 s), first tick immediately. */
  startHeartbeat(intervalMs = 25000) {
    const tick = async () => {
      if (!this.roomId) return;
      try {
        await this.setPresence(true);
        await this.rpc('mark_stale_players_offline', { p_room_id: this.roomId, p_stale_seconds: 90 });
      } catch {
        // network errors are already counted by countingFetch
      }
    };
    tick();
    this.timers.push(setInterval(tick, intervalMs));
  }

  /** Waiting-room fallback poll (room_cubit, 10 s). */
  startRoomPoll(intervalMs = 10000) {
    const roomId = this.roomId;
    const poll = () =>
      this.from('rooms')
        .select('*')
        .eq('id', roomId)
        .single()
        .then(
          () => {},
          () => {},
        );
    const t = setInterval(poll, intervalMs);
    this.timers.push(t);
    return () => {
      clearInterval(t);
      this.timers = this.timers.filter((x) => x !== t);
    };
  }

  stopTimers() {
    for (const t of this.timers) clearInterval(t);
    this.timers = [];
  }

  async close() {
    this.stopTimers();
    for (const ch of [...this.channels]) await this.removeChannel(ch);
    try {
      this.client.realtime.disconnect();
    } catch {
      // ignore
    }
  }
}
