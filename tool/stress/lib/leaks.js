// Realtime payload scanner. Runs on every payload as it arrives and keeps
// only evidence and counters. It checks fields and timing, not raw text:
// the imposter's player id is an ordinary player id that legitimately
// appears in players/hints/messages/votes rows.
//
// Immediate rules (fail on sight):
//   R1 any `rounds` row (new or old) whose phase is not 'results'
//   R2 any row carrying a non-null imposter_player_id outside results
//   R3 any `round_participants` payload (table is not published)
//   R4 a `rooms` row whose used_character_ids is not [] (regression of 011)
// Deferred rules (need the DB's truth, judged at the end of a step):
//   D1 a word (character id or name) reaching the round's imposter, or a
//      non-member, before the round was finalized
//   D2 another player's vote reaching a client before that round's results
//   D3 a payload about a room/round the receiver never belonged to

const UUID_RE = /[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/gi;
const NON_ASCII_RE = /[^\x00-\x7f]/;

export function makeCatalog(characters) {
  return {
    ids: new Set(characters.map((c) => c.id)),
    names: characters.map((c) => ({ id: c.id, name: c.name })).filter((c) => c.name?.length >= 2),
  };
}

function rows(payload) {
  const out = [];
  if (payload.new && Object.keys(payload.new).length) out.push(['new', payload.new]);
  if (payload.old && Object.keys(payload.old).length) out.push(['old', payload.old]);
  return out;
}

/** True when a DELETE carries only key columns (RLS tables send nothing else). */
export function isKeyOnlyDelete(payload) {
  if (payload.eventType !== 'DELETE') return false;
  const keys = Object.keys(payload.old ?? {});
  return keys.every((k) => k === 'id' || k.endsWith('_id'));
}

/**
 * ctx: { userId, playerIds:Set, roomIds:Set, roundIds:Set }
 * returns { roomId, immediate:[{rule, detail}], deferred:[{rule, ...}] }
 */
export function inspectPayload(ctx, payload, catalog, receivedAt = Date.now()) {
  const table = payload.table;
  const immediate = [];
  const deferred = [];
  const keyOnlyDelete = isKeyOnlyDelete(payload);
  let roomId = null;
  let roundId = null;

  if (table === 'round_participants') {
    immediate.push({ rule: 'R3', detail: 'round_participants payload delivered' });
  }

  for (const [side, row] of rows(payload)) {
    roomId ??= row.room_id ?? (table === 'rooms' ? row.id : null);
    roundId ??= row.round_id ?? (table === 'rounds' ? row.id : null);
    if (table === 'rounds' && row.phase !== undefined && row.phase !== 'results') {
      immediate.push({ rule: 'R1', detail: `${side} rounds row with phase=${row.phase}`, row });
    }
    if (row.imposter_player_id && row.phase !== 'results' && table !== 'rounds') {
      immediate.push({ rule: 'R2', detail: `${side} row of ${table} carries imposter_player_id`, row });
    }
    if (table === 'rounds' && row.imposter_player_id && row.phase === undefined) {
      immediate.push({ rule: 'R2', detail: `${side} rounds row has imposter_player_id but no phase`, row });
    }
    if (table === 'rooms' && row.used_character_ids !== undefined) {
      const used = row.used_character_ids;
      const empty = used === null || (Array.isArray(used) && used.length === 0) || used === '[]';
      if (!empty) immediate.push({ rule: 'R4', detail: 'rooms.used_character_ids is not empty', row });
    }
    if (table === 'votes' && row.voter_player_id && !ctx.playerIds.has(row.voter_player_id)) {
      deferred.push({ rule: 'D2', roundId: row.round_id, voter: row.voter_player_id, receivedAt });
    }
  }

  // D1: a word anywhere in the payload, except the revealed rounds row itself.
  const revealedRound = table === 'rounds' && payload.new?.phase === 'results';
  if (!revealedRound && !keyOnlyDelete) {
    const text = JSON.stringify(payload.new ?? {}) + JSON.stringify(payload.old ?? {});
    for (const id of text.match(UUID_RE) ?? []) {
      if (catalog.ids.has(id.toLowerCase())) {
        deferred.push({ rule: 'D1', characterId: id.toLowerCase(), table, receivedAt });
      }
    }
    if (NON_ASCII_RE.test(text)) {
      for (const c of catalog.names) {
        if (text.includes(c.name)) deferred.push({ rule: 'D1', characterId: c.id, table, receivedAt, byName: true });
      }
    }
  }

  // D3: foreign room or round.
  if (!keyOnlyDelete) {
    if (roomId && !ctx.roomIds.has(roomId)) deferred.push({ rule: 'D3', roomId, table, receivedAt });
    else if (!roomId && roundId && !ctx.roundIds.has(roundId)) {
      deferred.push({ rule: 'D3', roundId, table, receivedAt });
    }
  }

  return { table, roomId, roundId, keyOnlyDelete, immediate, deferred };
}

/** Keeps evidence bounded: counts everything, stores the first few per rule. */
export class LeakLog {
  constructor(limitPerRule = 50) {
    this.limit = limitPerRule;
    this.immediate = [];
    this.deferred = [];
    this.counts = {};
    this.inspected = 0;
    this.keyOnlyDeletes = 0;
  }

  record(receiver, result) {
    this.inspected += 1;
    if (result.keyOnlyDelete) this.keyOnlyDeletes += 1;
    for (const hit of result.immediate) this.#push(this.immediate, receiver, result, hit);
    for (const hit of result.deferred) this.#push(this.deferred, receiver, result, hit);
  }

  #push(list, receiver, result, hit) {
    this.counts[hit.rule] = (this.counts[hit.rule] ?? 0) + 1;
    // Deferred hits must all be kept to be judged; they are rare by design.
    const cap = list === this.deferred ? 5000 : this.limit;
    const storedKey = `${list === this.deferred ? 'd' : 'i'}:${hit.rule}`;
    this.stored ??= {};
    if ((this.stored[storedKey] ?? 0) >= cap) return;
    this.stored[storedKey] = (this.stored[storedKey] ?? 0) + 1;
    list.push({ ...hit, receiver, table: result.table, roomId: hit.roomId ?? result.roomId });
  }

  drainDeferred() {
    const out = this.deferred;
    this.deferred = [];
    for (const k of Object.keys(this.stored ?? {})) if (k.startsWith('d:')) this.stored[k] = 0;
    return out;
  }
}
