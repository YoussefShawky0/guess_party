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
