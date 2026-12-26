// Reads Postgres "deadlock detected" reports out of the db container log and
// says who blocked whom, in short normalised statements, per scenario.
//
// A report looks like (log_line_prefix '%h %m [%p] %q%u@%d '):
//   <host> 2026-12-25 22:33:27.476 UTC [418] authenticator@postgres ERROR:  deadlock detected
//   <host> ... [418] ... DETAIL:  Process 418 waits for ShareLock on transaction 1447; blocked by process 415.
//   <TAB>Process 415 waits for ShareLock on transaction 1448; blocked by process 418.
//   <TAB>Process 418: WITH pgrst_source AS (UPDATE "public"."players" SET ...
//   <TAB>Process 415: ...
//   <host> ... [418] ... HINT:  See server log for query details.
//   <host> ... [418] ... CONTEXT:  while locking tuple (0,14) in relation "rooms"
//   <TAB>SQL statement "select ..."
//   <TAB>PL/pgSQL function public.enforce_room_capacity() line 7 at SQL statement
//   <host> ... [418] ... STATEMENT:  <the statement of the process that got the error>

const HEADER = /(\d{4}-\d\d-\d\d) (\d\d:\d\d:\d\d(?:\.\d+)?) UTC \[(\d+)\][^:]*?\b(ERROR|DETAIL|HINT|CONTEXT|STATEMENT|LOG|WARNING|FATAL):\s+(.*)$/;

/** Turns a PostgREST or SQL statement into "rpc join_room" / "PATCH players(is_online,last_seen_at)". */
export function normaliseStatement(sql) {
  const s = String(sql ?? '').replace(/\s+/g, ' ').trim();
  const rpc = /pgrst_call[\s\S]*?"public"\."(\w+)"\(/.exec(s) ?? /^select (?:\* from )?(?:public\.)?(\w+)\(/i.exec(s);
  if (rpc) return `rpc ${rpc[1]}`;
  const upd = /UPDATE "public"\."(\w+)" SET (.*?) FROM \(SELECT/.exec(s);
  if (upd) {
    const cols = [...upd[2].matchAll(/"(\w+)" =/g)].map((m) => m[1]);
    return `PATCH ${upd[1]}(${cols.join(',')})`;
  }
  const ins = /INSERT INTO "public"\."(\w+)"/.exec(s);
  if (ins) return `POST ${ins[1]}${/ON CONFLICT/i.test(s) ? ' (upsert)' : ''}`;
  const del = /DELETE FROM "public"\."(\w+)"/.exec(s);
  if (del) return `DELETE ${del[1]}`;
  const sel = /FROM "public"\."(\w+)"/.exec(s);
  if (sel) return `GET ${sel[1]}`;
  return s.length > 90 ? `${s.slice(0, 90)}…` : s;
}

function finish(entry) {
  const edges = [...entry.detail.matchAll(/Process (\d+) waits for (\w+) on (.+?); blocked by process (\d+)\./g)].map((m) => ({
    waiter: m[1], lock: m[2], on: m[3].replace(/\d+/g, 'N'), blocker: m[4],
  }));
  const statements = {};
  for (const m of entry.detail.matchAll(/(?:^|\n)\s*Process (\d+): ([^\n]*)/g)) statements[m[1]] = normaliseStatement(m[2]);
  const functions = [...new Set([...entry.context.matchAll(/PL\/pgSQL function ([\w.]+)\(/g)].map((m) => m[1]))];
  const relation = /while (\w+) tuple \([^)]*\) in relation "(\w+)"/.exec(entry.context);
  const who = (pid) => statements[pid] ?? `pid ${pid}`;
  const pairs = edges.map((e) => `${who(e.waiter)} waits for ${who(e.blocker)} (${e.lock} on ${e.on})`);
  const signature = [...new Set(Object.values(statements))].sort().join(' <-> ')
    + (functions.length ? ` [in ${functions.join(', ')}]` : '')
    + (relation ? ` [${relation[1]} ${relation[2]}]` : '');
  return {
    at: entry.at,
    victimPid: entry.pid,
    victim: who(entry.pid),
    edges,
    statements,
    pairs,
    functions,
    relation: relation ? relation[2] : null,
    signature,
  };
}

/** All deadlock reports in [text] (a whole db.log). */
export function parseDeadlocks(text) {
  const out = [];
  let cur = null;
  let section = null;
  for (const line of String(text).split(/\r?\n/)) {
    const h = HEADER.exec(line);
    if (h) {
      const [, day, time, pid, kind, rest] = h;
      if (kind === 'ERROR' && /^deadlock detected/.test(rest)) {
        if (cur) out.push(finish(cur));
        cur = { at: `${day}T${time}Z`, pid, detail: '', context: '' };
        section = null;
        continue;
      }
      if (cur && pid === cur.pid && (kind === 'DETAIL' || kind === 'CONTEXT' || kind === 'HINT')) {
        section = kind === 'DETAIL' ? 'detail' : kind === 'CONTEXT' ? 'context' : null;
        if (section) cur[section] += `${rest}\n`;
        continue;
      }
      if (cur) {
        out.push(finish(cur));
        cur = null;
      }
      section = null;
      continue;
    }
    if (cur && section && /^\s/.test(line)) cur[section] += `${line.trim()}\n`;
  }
  if (cur) out.push(finish(cur));
  return out;
}

/** Puts each deadlock in the scenario whose [startedAt, endedAt] window holds it. */
export function groupByScenario(deadlocks, scenarios) {
  const windows = (scenarios ?? [])
    .filter((s) => s.startedAt && s.endedAt)
    .map((s) => ({ name: s.name, from: Date.parse(s.startedAt), to: Date.parse(s.endedAt) }));
  const groups = new Map();
  for (const d of deadlocks) {
    const t = Date.parse(d.at);
    const name = windows.find((w) => t >= w.from - 1000 && t <= w.to + 1000)?.name ?? 'outside any scenario';
    const key = `${name}|${d.signature}`;
    const g = groups.get(key) ?? { scenario: name, signature: d.signature, count: 0, example: d };
    g.count += 1;
    groups.set(key, g);
  }
  return [...groups.values()].sort((a, b) => b.count - a.count);
}

export function renderDeadlocks(groups) {
  if (!groups.length) return '## Deadlocks: who blocked whom\n\nNo deadlock report in the database log.\n';
  const lines = ['## Deadlocks: who blocked whom', '', '| scenario | count | statements (normalised) | first example |', '|---|---|---|---|'];
  const cell = (s) => String(s).replace(/\|/g, '\\|');
  for (const g of groups) {
    lines.push(`| ${cell(g.scenario)} | ${g.count} | ${cell(g.signature)} | ${cell(g.example.pairs.join('; '))} at ${g.example.at} |`);
  }
  return `${lines.join('\n')}\n`;
}
