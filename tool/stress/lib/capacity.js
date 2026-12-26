// Free-plan arithmetic from measured numbers. Every row carries its formula
// so the summary shows the work. Runner speed is not the hosted server's
// speed: these are estimates of quota use, not of latency.

export const FREE_PLAN = {
  realtimeConnections: 200,
  realtimeMessagesPerSecond: 100,
  realtimeMessagesPerMonth: 2_000_000,
  databaseBytes: 500 * 1024 * 1024,
  egressBytes: 5 * 1024 ** 3,
};

const fmt = (n) => (Number.isFinite(n) ? Math.round(n * 100) / 100 : n);

/** App defaults for a human game: 5 rounds of 60 s hints, ~60 s voting, 30 s results. */
export function realisticGameMinutes({ rounds = 5, hintsSeconds = 60, votingSeconds = 60, resultsSeconds = 30 } = {}) {
  return (rounds * (hintsSeconds + votingSeconds + resultsSeconds)) / 60;
}

/**
 * Room codes, as create_room (20261213000000_local_player_order.sql) makes them:
 * lpad(((floor(random() * 900000) + 100000)::integer)::text, 6, '0'), up to 20
 * tries on a unique-index conflict. join_room looks up btrim(code) among
 * online rooms of ANY status: ROOM_ALREADY_STARTED and ROOM_FULL also confirm
 * that a code exists; only ROOM_NOT_FOUND is a miss.
 */
export const ROOM_CODE = {
  length: 6,
  alphabet: '0123456789',
  first: 100000,
  last: 999999,
  size: 900000,
  source: 'Postgres random() (not a CSPRNG), uniform over 100000..999999; 10 wrong codes per account per 10 minutes',
};

/**
 * The wrong-code limit of join_room and find_joinable_room
 * (20270101000000): misses per account in one fixed window; after that every
 * call answers TOO_MANY_ATTEMPTS (HTTP 429) until the window ends.
 */
export const CODE_LIMIT = { misses: 10, windowSeconds: 600 };

/** Long-run guesses per second one account gets under the limit. */
export const limitedGuessRate = (limit = CODE_LIMIT) => limit.misses / limit.windowSeconds;

/**
 * Splits join answers by code. ROOM_NOT_FOUND is a miss and
 * TOO_MANY_ATTEMPTS a refusal that says nothing about the code; every other
 * answer (joined, ROOM_FULL, ROOM_ALREADY_STARTED) confirms a room exists.
 */
export function guessOutcome(outcome) {
  let misses = 0;
  let limited = 0;
  let found = 0;
  for (const [code, n] of Object.entries(outcome)) {
    if (code === 'ROOM_NOT_FOUND') misses += n;
    else if (code === 'TOO_MANY_ATTEMPTS') limited += n;
    else found += n;
  }
  return { misses, limited, found, answered: misses + found };
}

/**
 * Expected time to hit a room by guessing codes without repeats (each guess
 * is a fresh code). With K live codes among N, the first hit comes after
 * (N + 1) / (K + 1) guesses on average (about N/K when K is small), so the
 * seconds are that divided by the rate. rate is what ONE client measured;
 * c clients in parallel divide the time by c. K is assumed steady meanwhile.
 */
export function guessEstimate({ rate, existing, waiting, size = ROOM_CODE.size }) {
  const guesses = (k) => (k > 0 ? (size + 1) / (k + 1) : null);
  const secs = (k) => (k > 0 && rate > 0 ? guesses(k) / rate : null);
  const r = (v) => (v === null ? null : Math.round(v * 10) / 10);
  return {
    guessesPerSecondOneClient: r(rate),
    codeSpace: size,
    liveOnlineRooms: existing,
    waitingOnlineRooms: waiting,
    expectedGuessesToAnyRoom: existing > 0 ? Math.round(guesses(existing)) : null,
    expectedSecondsToAnyRoom: r(secs(existing)),
    expectedSecondsToAWaitingRoom: r(secs(waiting)),
    expectedSecondsToAWaitingRoomIf100Waiting: r(secs(100)),
    expectedSecondsToAWaitingRoomIf1000Waiting: r(secs(1000)),
    formula: `(${size} + 1) / (rooms + 1) / ${r(rate)} guesses/s, one client; c clients: divide by c`,
  };
}

/**
 * m = {
 *   avgPlayers,                 players per room (measured)
 *   games,                      games finished in the load steps
 *   eventMessagesPerGame,       realtime deliveries per game not caused by heartbeats
 *   heartbeatMessagesPerRoomMinute, deliveries per room-minute caused by heartbeats
 *   realGameMinutes,            human game length (assumption, shown)
 *   dbBytesPerGame, dbBytesNow,
 *   eventEgressPerGame,         HTTP + realtime bytes per game, event part
 *   timeEgressPerPlayerMinute,  heartbeat/poll bytes per player-minute
 * }
 */
export function freePlanCapacity(m, plan = FREE_PLAN) {
  const rows = [];
  const add = (limit, formula, value) => {
    rows.push({ limit, formula, value: fmt(value) });
    return value;
  };
  const players = Math.max(1, m.avgPlayers || 1);

  const roomsByConn = add(
    'concurrent rooms by 200 realtime connections',
    `floor(${plan.realtimeConnections} / ${fmt(players)} players per room)`,
    Math.floor(plan.realtimeConnections / players),
  );

  const msgsPerGame = add(
    'realtime messages per human game',
    `${fmt(m.eventMessagesPerGame)} event + ${fmt(m.heartbeatMessagesPerRoomMinute)}/min heartbeat x ${fmt(m.realGameMinutes)} min`,
    m.eventMessagesPerGame + m.heartbeatMessagesPerRoomMinute * m.realGameMinutes,
  );
  const msgsPerRoomSecond = add(
    'realtime messages per second per playing room',
    `${fmt(msgsPerGame)} / (${fmt(m.realGameMinutes)} x 60)`,
    msgsPerGame / (m.realGameMinutes * 60),
  );
  const roomsByRate = add(
    'concurrent rooms by 100 messages/s',
    `floor(${plan.realtimeMessagesPerSecond} / ${fmt(msgsPerRoomSecond)})`,
    msgsPerRoomSecond > 0 ? Math.floor(plan.realtimeMessagesPerSecond / msgsPerRoomSecond) : Infinity,
  );
  const gamesByMessages = add(
    'games per month by 2,000,000 messages',
    `floor(${plan.realtimeMessagesPerMonth} / ${fmt(msgsPerGame)})`,
    msgsPerGame > 0 ? Math.floor(plan.realtimeMessagesPerMonth / msgsPerGame) : Infinity,
  );
  const dbFree = Math.max(0, plan.databaseBytes - (m.dbBytesNow || 0));
  const gamesByDb = add(
    'games until the 500 MB database is full',
    `floor((${plan.databaseBytes} - ${m.dbBytesNow} now) / ${fmt(m.dbBytesPerGame)} bytes per game)`,
    m.dbBytesPerGame > 0 ? Math.floor(dbFree / m.dbBytesPerGame) : Infinity,
  );
  const egressPerGame = add(
    'egress bytes per human game',
    `${fmt(m.eventEgressPerGame)} event + ${fmt(m.timeEgressPerPlayerMinute)} x ${fmt(players)} players x ${fmt(m.realGameMinutes)} min`,
    m.eventEgressPerGame + m.timeEgressPerPlayerMinute * players * m.realGameMinutes,
  );
  const gamesByEgress = add(
    'games per month by 5 GB egress',
    `floor(${plan.egressBytes} / ${fmt(egressPerGame)})`,
    egressPerGame > 0 ? Math.floor(plan.egressBytes / egressPerGame) : Infinity,
  );

  const concurrentRooms = Math.min(roomsByConn, roomsByRate);
  const monthly = [
    ['messages', gamesByMessages],
    ['egress', gamesByEgress],
  ];
  const [binding, gamesPerMonth] = monthly.reduce((a, b) => (b[1] < a[1] ? b : a));
  return {
    rows,
    concurrentRooms,
    concurrentPlayers: Math.floor(concurrentRooms * players),
    concurrentBinding: roomsByConn <= roomsByRate ? 'connections' : 'messages per second',
    gamesPerMonth,
    monthlyBinding: binding,
    // The database is not monthly: it fills once unless old rooms are deleted.
    gamesUntilDatabaseFull: gamesByDb,
  };
}
