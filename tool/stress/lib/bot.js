// One signed-in device. makeClient() is the only place a Supabase client is
// created, and every request it sends passes the localhost guard (events.js).
import { createClient } from '@supabase/supabase-js';
import { assertLocalUrl } from './env.js';
import { inspectPayload } from './leaks.js';
import { countingFetch, isHeartbeatOnly } from './events.js';

export { roomUpdated, playerArrived, isHeartbeatOnly } from './events.js';

const SUBSCRIBE_TIMEOUT_MS = 20000;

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
    if (full.table === 'players') this.#trackPlayerRow(payload);
    const hits = this.canaryWaiters.filter((w) => w.match(full));
    if (hits.length) this.canaryWaiters = this.canaryWaiters.filter((w) => !hits.includes(w));
    for (const w of hits) w.resolve(true);
    for (const fn of this.listeners) fn(full);
    if (handler) {
      try {
        handler(full);
      } catch (error) {
        ctx.findings.warn('App-like handler threw', String(error?.stack ?? error), { key: 'handler-threw' });
      }
    }
  }

  /**
   * Remembers the last copy of each players row this client saw. An UPDATE
   * that differs from it only in last_seen_at is a heartbeat echo: since
   * 20261229000000 a heartbeat must not reach Realtime at all.
   */
  #trackPlayerRow(payload) {
    const row = payload.new;
    if (!row?.id) return;
    this.playerRows ??= new Map();
    const prev = this.playerRows.get(row.id);
    if (payload.eventType === 'UPDATE' && prev && isHeartbeatOnly(prev, row)) {
      // A retried join_room of an online player also rewrites only last_seen_at
      // (as postgres, so it is not absorbed). That is not a heartbeat.
      const rejoin = this.ctx.rejoins?.get(row.id) ?? 0;
      if (Date.now() - rejoin < 10000) this.ctx.metrics.rejoinEchoes = (this.ctx.metrics.rejoinEchoes ?? 0) + 1;
      else this.ctx.metrics.heartbeatEchoes += 1;
    }
    this.playerRows.set(row.id, row);
  }

  /** Call before re-sending join_room for a seat this user already holds. */
  markRejoin(playerId) {
    if (!playerId) return;
    this.ctx.rejoins ??= new Map();
    this.ctx.rejoins.set(playerId, Date.now());
  }

  seedPlayerRows(rows) {
    this.playerRows ??= new Map();
    for (const r of rows ?? []) if (r?.id) this.playerRows.set(r.id, r);
  }

  /** Joins one channel; resolves {ok, reason} once SUBSCRIBED or failed. */
  subscribe(topic, bindings, { broadcast = false, timeoutMs = SUBSCRIBE_TIMEOUT_MS } = {}) {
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
      const timer = setTimeout(() => finish(false, 'SUBSCRIBE_TIMEOUT'), timeoutMs);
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
    const initial = await this.from(table).select('*').eq(column, value);
    if (table === 'players') this.seedPlayerRows(initial.data);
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

  /**
   * Resolves true when a realtime payload matching [match] arrives, false
   * after [timeoutMs]. Arm it BEFORE the write that should produce the event.
   * (Heartbeats no longer produce one: they go to private.player_presence.)
   */
  canary(match, timeoutMs = 15000) {
    if (typeof match !== 'function') throw new TypeError('canary(match, timeoutMs): match must be a payload predicate');
    return new Promise((resolve) => {
      const waiter = { match, resolve: null };
      const t = setTimeout(() => {
        this.canaryWaiters = this.canaryWaiters.filter((w) => w !== waiter);
        resolve(false);
      }, timeoutMs);
      waiter.resolve = (v) => {
        clearTimeout(t);
        resolve(v);
      };
      this.canaryWaiters.push(waiter);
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
