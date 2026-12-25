// Part 3b: direct REST reads and writes on every public table and column,
// plus a GraphQL probe. A refused write must change nothing: each table's
// checksum is compared before and after its write batch.
import { readyRoom, startRound, teardown, must, chat } from '../lib/room.js';
import { makeBots, makeAnonBot } from '../lib/users.js';
import { publicTables, tableChecksum } from '../lib/db.js';
import { assertLocalUrl } from '../lib/env.js';

const CATALOG_TABLES = new Set(['categories', 'characters']);

function valueFor(type, bot, rng) {
  if (type === 'uuid') return bot?.playerId ?? rng.uuid();
  if (/int|numeric|double|real/.test(type)) return 999;
  if (type === 'boolean') return true;
  if (/timestamp/.test(type)) return new Date().toISOString();
  if (type === 'date') return '2026-01-05';
  if (/json/.test(type)) return { a: 1 };
  if (type === 'ARRAY') return [];
  return 'xx';
}

function ownsRow(row, bot) {
  return Object.values(row).some((v) => v === bot.userId || (bot.playerId && v === bot.playerId));
}

async function readChecks(ctx, fx, tables, actors) {
  const f = ctx.findings;
  for (const [who, bot] of actors) {
    for (const table of tables.keys()) {
      const { data, error } = await bot.from(table).select('*').limit(1000);
      f.checks += 1;
      if (error || !data?.length) continue;
      const bad = data.filter((row) => {
        if (CATALOG_TABLES.has(table)) return false;
        if (who === 'no login' || who === 'stranger') return !ownsRow(row, bot);
        if (row.room_id && !bot.roomIds.has(row.room_id)) return true;
        if (table === 'rounds' && row.phase !== 'results') return true;
        if (table === 'votes' && row.voter_player_id !== bot.playerId) {
          return ctx.truth.get(row.round_id)?.phase !== 'results';
        }
        return false;
      });
      f.expect(bad.length === 0, `REST read leak: ${who} reads ${table}`, { rows: bad.slice(0, 3), total: bad.length }, { key: `restread-${who}-${table}` });
    }
  }
  // Column-level: nobody in the room may select the secrets of the live round.
  const { data } = await fx.guests[0].from('rounds').select('id, imposter_player_id, character_id').eq('id', fx.roundId);
  f.expect(!data?.length, 'Live round secrets readable by a member through REST', data);
}

async function writeChecks(ctx, fx, tables, actors, rng) {
  const f = ctx.findings;
  let tried = 0;
  for (const [table, cols] of tables) {
    const before = await tableChecksum(ctx.db, table);
    const evidence = [];
    for (const [who, bot] of actors) {
      const row = Object.fromEntries(cols.map((c) => [c.column_name, valueFor(c.data_type, bot, rng)]));
      const key = cols[0].column_name;
      const attempts = [['insert', () => bot.from(table).insert(row).select()], ['delete', () => bot.from(table).delete().not(key, 'is', null).select()]];
      for (const c of cols) {
        // The one direct write the app makes: its own presence columns.
        if (table === 'players' && who === 'member' && ['is_online', 'last_seen_at'].includes(c.column_name)) continue;
        attempts.push([`update ${c.column_name}`, () => bot.from(table).update({ [c.column_name]: valueFor(c.data_type, bot, rng) }).not(key, 'is', null).select()]);
      }
      for (const [what, run] of attempts) {
        const r = await run();
        tried += 1;
        if (!r.error && r.data?.length) evidence.push({ who, what, rows: r.data.length });
      }
    }
    const after = await tableChecksum(ctx.db, table);
    f.expect(before === after && evidence.length === 0, `Direct REST write changed ${table}`, { before, after, evidence: evidence.slice(0, 10) }, { key: `restwrite-${table}` });
  }
  // Presence of another player is not mine to change.
  const victim = fx.guests[1];
  const was = await ctx.db.one('select is_online from public.players where id = $1', [victim.playerId]);
  for (const bot of [fx.guests[0], fx.stranger]) {
    await bot.from('players').update({ is_online: false }).eq('id', victim.playerId);
  }
  const now = await ctx.db.one('select is_online from public.players where id = $1', [victim.playerId]);
  f.expect(was.is_online === now.is_online, "Another player's presence changed by a direct write", { was, now });
  return tried;
}

async function graphqlProbe(ctx, actors) {
  const url = `${ctx.stack.apiUrl}/graphql/v1`;
  assertLocalUrl(url, 'GraphQL URL');
  const out = {};
  for (const [who, bot] of actors) {
    const headers = { apikey: ctx.stack.anonKey, 'content-type': 'application/json', authorization: `Bearer ${bot.user?.token ?? ctx.stack.anonKey}` };
    const body = JSON.stringify({ query: '{ playersCollection(first: 50) { edges { node { id username room_id } } } roundsCollection(first: 50) { edges { node { id imposter_player_id character_id phase } } } }' });
    try {
      const res = await fetch(url, { method: 'POST', headers, body });
      const json = await res.json().catch(() => null);
      const players = json?.data?.playersCollection?.edges ?? [];
      const rounds = (json?.data?.roundsCollection?.edges ?? []).filter((e) => e.node.phase !== 'results');
      out[who] = { status: res.status, players: players.length, liveRounds: rounds.length };
      const foreign = players.filter((e) => !bot.roomIds.has(e.node.room_id));
      ctx.findings.expect(foreign.length === 0 && rounds.length === 0, `GraphQL leak for ${who}`, { foreign: foreign.slice(0, 3), rounds: rounds.slice(0, 3) });
    } catch (error) {
      out[who] = { error: String(error.message) };
    }
  }
  return out;
}

export async function abuseRest(ctx, rng) {
  const victim = await readyRoom(ctx, rng, 4, { prefix: 'rv' });
  const [stranger] = await makeBots(ctx, 1, { prefix: 'rx' });
  try {
    const { roundId } = await startRound(ctx, victim);
    must(await chat(victim.guests[0], victim.room.id, roundId, 'fixture'), 'send_chat_message');
    const fx = { ...victim, roundId, stranger };
    const tables = new Map();
    for (const c of await publicTables(ctx.db)) {
      if (!tables.has(c.table_name)) tables.set(c.table_name, []);
      tables.get(c.table_name).push(c);
    }
    const actors = [['no login', makeAnonBot(ctx)], ['stranger', stranger], ['member', victim.guests[0]]];
    await readChecks(ctx, fx, tables, actors);
    const tried = await writeChecks(ctx, fx, tables, actors, rng);
    ctx.results.numbers.graphql = await graphqlProbe(ctx, actors);
    return `${tables.size} tables, ${tried} write attempts`;
  } finally {
    await teardown([...victim.bots, stranger]);
  }
}
