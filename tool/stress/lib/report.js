// Markdown summary (also written to $GITHUB_STEP_SUMMARY by the workflow).

const n = (v) => (v === null || v === undefined ? '-' : typeof v === 'number' ? Math.round(v * 10) / 10 : v);
const esc = (s) => String(s ?? '').replace(/\|/g, '\\|').replace(/\n/g, ' ');

function table(headers, rows) {
  return [`| ${headers.join(' | ')} |`, `|${headers.map(() => '---').join('|')}|`, ...rows.map((r) => `| ${r.map(esc).join(' | ')} |`)].join('\n');
}

export function renderMarkdown(res) {
  const out = [];
  const fails = res.findings.filter((f) => f.severity === 'fail');
  const warns = res.findings.filter((f) => f.severity === 'warn');
  const excs = res.findings.filter((f) => f.severity === 'exception');
  const left = res.findings.filter((f) => f.severity === 'incomplete');
  out.push(`# Server stress: ${res.verdict ?? (fails.length ? 'FAIL' : 'PASS')}`);
  if (left.length) {
    out.push('## Left out (the run is INCOMPLETE, not a pass)');
    out.push(table(['scenario', 'what did not run', 'evidence'], left.map((w) => [w.scenario, w.title, w.evidence.slice(0, 300)])));
  }
  out.push(
    `Seed **${res.options.seed}**, profile ${res.options.profile}, load steps ${res.options.steps.join(', ')} rooms, ` +
      `${res.options.minPlayers}-${res.options.maxPlayers} players. ${res.checks} checks. Token path: ${res.auth?.tokenMode ?? '-'}.`,
  );
  out.push(
    '> Runner speed is not the hosted server\'s speed: latencies here describe a GitHub runner with everything on one machine. ' +
      'The seed fixes the harness\'s choices only; the server\'s own random() (imposter, word, room code) is not seeded.',
  );
  if (fails.length) {
    out.push('## Failures');
    for (const f of fails) {
      out.push(`### ${esc(f.title)}${f.count > 1 ? ` (x${f.count})` : ''}\nscenario \`${f.scenario}\`, seed ${f.seed}\n\n\`\`\`\n${f.evidence}\n\`\`\``);
    }
  }
  out.push('## Scenarios');
  out.push(table(['scenario', 'result', 'seconds', 'calls', 'note'], res.scenarios.map((s) => [s.name, s.result, n(s.seconds), s.calls ?? '-', s.note ?? ''])));
  if (warns.length) {
    out.push('## Warnings (reported, not failing)');
    out.push(table(['scenario', 'finding', 'count', 'evidence'], warns.map((w) => [w.scenario, w.title, w.count, w.evidence.slice(0, 300)])));
  }
  if (excs.length) {
    out.push('## Scoped exceptions');
    out.push(table(['scenario', 'what', 'evidence'], excs.map((w) => [w.scenario, w.title, w.evidence.slice(0, 300)])));
  }
  const m = res.metrics;
  out.push('## Calls');
  const calls = Object.entries(m.calls).sort((a, b) => b[1].n - a[1].n).slice(0, 40);
  out.push(table(['call', 'n', 'p50 ms', 'p95 ms', 'p99 ms', 'errors'], calls.map(([k, c]) => [k, c.n, n(c.p50), n(c.p95), n(c.p99),
    Object.entries(c.errors).map(([e, x]) => `${e}:${x}`).join(' ').slice(0, 120)])));
  const refusals500 = Object.values(m.refusals5xx ?? {}).reduce((a, x) => a + x.n, 0);
  out.push(`Server-fault 5xx responses: **${m.http5xx.length}**. Business refusals PostgREST sent as 500 (P0001/P0002, counted as refusals): ${refusals500}. ` +
    `Egress counted: ${n(m.egressBytes / 1e6)} MB HTTP + ${n(m.realtime.bytes / 1e6)} MB realtime.`);
  out.push('## Realtime');
  out.push(`Delivered ${m.realtime.total} messages; delay p50 ${n(m.realtime.delayMs.p50)} ms, p95 ${n(m.realtime.delayMs.p95)} ms, p99 ${n(m.realtime.delayMs.p99)} ms. ` +
    `Channels subscribed ${m.channels.subscribed}, failed ${m.channels.failed} ${JSON.stringify(m.channels.failures)}. ` +
    `Players UPDATEs with only last_seen_at changed, whole run: ${m.heartbeatEchoes ?? 0} ` +
    '(includes race fixtures that backdate last_seen_at; the expectation of 0 is per load step, see "heartbeat echoes" below).');
  out.push(table(['table', 'messages'], Object.entries(m.realtime.byTable).sort((a, b) => b[1] - a[1])));
  if (res.steps?.length) {
    out.push('## Load steps');
    out.push(table(['rooms', 'players', 'games', 'rounds', 'msgs/room/min', 'heartbeats sent', 'heartbeat echoes', 'db bytes/game', 'peak DB connections', 'canaries missing/armed', 'Realtime delay p95 ms', 'as busy as rooms of people'],
      res.steps.map((s) => [s.rooms, s.players, s.games, s.rounds, n(s.msgsPerRoomMinute), s.heartbeatsSent ?? '-', s.heartbeatEchoes ?? '-', n(s.dbBytesPerGame), s.peakConnections,
        `${s.canaryMissing}/${s.canaryChecked ?? '-'}`, n(s.realtimeDelayMs?.p95), s.humanRooms ?? '-'])));
  }
  const g = res.numbers?.codeGuessing;
  if (g?.codeSpace) {
    out.push('## Room code guessing');
    out.push(`${g.codeSpace} possible codes (6 digits; 10 wrong codes per account per 10 minutes, then HTTP 429). ` +
      `One client made ${g.guesses} calls in ${n(g.seconds)} s, ${g.refusedByLimit ?? 0} refused by the limit, and found ${g.roomsFound} rooms ` +
      `(measured hit rate ${g.hitRateMeasured ?? '-'}, expected ${g.hitRateExpected}). ` +
      `The times below use ${n(g.guessesPerSecondOneClient)} guesses/s per account.`);
    out.push(table(['live online rooms', 'waiting', 'expected s to any room', 'expected s to a waiting room', 'if 100 waiting', 'if 1000 waiting', 'formula'],
      [[g.liveOnlineRooms, g.waitingOnlineRooms, n(g.expectedSecondsToAnyRoom), n(g.expectedSecondsToAWaitingRoom),
        n(g.expectedSecondsToAWaitingRoomIf100Waiting), n(g.expectedSecondsToAWaitingRoomIf1000Waiting), g.formula]]));
  }
  if (res.capacity) {
    const c = res.capacity;
    out.push('## Free plan estimate');
    out.push(`About **${c.concurrentRooms} rooms / ${c.concurrentPlayers} players at the same time** (bound: ${c.concurrentBinding}), ` +
      `**${c.gamesPerMonth} games a month** (bound: ${c.monthlyBinding}); the 500 MB database fills after ${c.gamesUntilDatabaseFull} games. ` +
      `Assumes a human game of ${n(c.assumptions.realGameMinutes)} min and one message counted per delivery per client.`);
    out.push(table(['quantity', 'arithmetic', 'value'], c.rows.map((r) => [r.limit, r.formula, r.value])));
  }
  if (res.numbers) {
    out.push('## Other numbers');
    out.push(table(['what', 'value'], Object.entries(res.numbers).map(([k, v]) => [k, typeof v === 'object' ? JSON.stringify(v) : v])));
  }
  out.push('## Not covered');
  out.push(res.notCovered.map((x) => `- ${x}`).join('\n'));
  return `${out.join('\n\n')}\n`;
}
