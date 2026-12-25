// Direct database access for invariants, truth lookups and a few fixtures
// (backdating last_seen_at). Uses the local DB_URL from `supabase status`.
import pg from 'pg';
import { assertLocalUrl } from './env.js';

export function openDb(stack) {
  assertLocalUrl(stack.dbUrl, 'DB_URL');
  const pool = new pg.Pool({ connectionString: stack.dbUrl, max: 4, application_name: 'stress-harness' });
  pool.on('error', () => {});
  const q = async (sql, params = []) => (await pool.query(sql, params)).rows;
  return {
    pool,
    q,
    async one(sql, params) {
      return (await q(sql, params))[0] ?? null;
    },
    end: () => pool.end(),
  };
}

export async function dbStats(db) {
  const row = await db.one(`
    select pg_database_size(current_database())::bigint as db_bytes,
           (select deadlocks from pg_stat_database where datname = current_database())::bigint as deadlocks,
           (select count(*) from pg_stat_activity)::int as connections,
           (select count(*) from pg_stat_activity where state = 'active')::int as active,
           (select coalesce(sum(pg_total_relation_size(c.oid)), 0)
              from pg_class c join pg_namespace n on n.oid = c.relnamespace
             where c.relkind = 'r' and n.nspname in ('public', 'private', 'auth'))::bigint as table_bytes`);
  return {
    dbBytes: Number(row.db_bytes),
    deadlocks: Number(row.deadlocks),
    connections: row.connections,
    active: row.active,
    tableBytes: Number(row.table_bytes),
  };
}

export async function connectionsByRole(db) {
  return db.q(`select coalesce(usename, '-') as role, coalesce(application_name, '') as app, count(*)::int as n
               from pg_stat_activity group by 1, 2 order by 3 desc limit 15`);
}

/** The secret truth of a round (never sent to a client). */
export async function roundTruth(db, roundId) {
  return db.one(
    `select r.id, r.room_id, r.round_number, r.phase, r.imposter_player_id, r.character_id,
            c.name as word, r.scores_finalized_at,
            array(select rp.player_id from public.round_participants rp where rp.round_id = r.id) as participants
     from public.rounds r left join public.characters c on c.id = r.character_id where r.id = $1`,
    [roundId],
  );
}

export async function votesOf(db, roundId) {
  return db.q(
    `select id, voter_player_id, voted_player_id, created_at from public.votes where round_id = $1 order by voter_player_id`,
    [roundId],
  );
}

export async function scoresOf(db, roomId) {
  const rows = await db.q(`select id, coalesce(score, 0)::int as score from public.players where room_id = $1`, [roomId]);
  return Object.fromEntries(rows.map((r) => [r.id, r.score]));
}

/**
 * Makes players look stale to mark_stale_players_offline (fixture only).
 * Since 20261229000000 heartbeats land in private.player_presence and the
 * cleanup reads the greater of both stamps, so both are backdated. The
 * cleanup never treats less than 60 s as stale: pass seconds well above it.
 */
export async function backdatePlayers(db, playerIds, seconds) {
  await db.q(
    `update public.players set last_seen_at = now() - make_interval(secs => $2) where id = any($1::uuid[])`,
    [playerIds, seconds],
  );
  const presence = await db.one(`select to_regclass('private.player_presence') is not null as present`);
  if (presence?.present) {
    await db.q(
      `update private.player_presence set last_seen_at = now() - make_interval(secs => $2) where player_id = any($1::uuid[])`,
      [playerIds, seconds],
    );
  }
}

export async function loadCatalog(db) {
  return db.q(`select id::text, name, category from public.characters where coalesce(is_active, true)`);
}

export async function publicTables(db) {
  return db.q(`
    select c.table_name, c.column_name, c.data_type, c.is_nullable
    from information_schema.columns c
    join information_schema.tables t on t.table_schema = c.table_schema and t.table_name = c.table_name
    where c.table_schema = 'public' and t.table_type = 'BASE TABLE'
    order by c.table_name, c.ordinal_position`);
}

/** md5 of a whole table, to prove a refused write changed nothing. */
export async function tableChecksum(db, table, exclude = []) {
  const safe = table.replace(/[^a-z0-9_]/g, '');
  const row = await db.one(
    `select md5(coalesce(string_agg((to_jsonb(t) - $1::text[])::text, '|' order by (to_jsonb(t) - $1::text[])::text), '')) as h,
            count(*)::int as n
     from public.${safe} t`,
    [exclude],
  );
  return `${row.n}:${row.h}`;
}
