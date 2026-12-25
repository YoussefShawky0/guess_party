// Pass/fail evidence. There is no allowlist and no expected-failure list:
// every 'fail' fails the run. 'warn' is reported prominently but does not
// fail; 'exception' marks a documented, scoped carve-out (always listed).

const MAX_EVIDENCE_CHARS = 4000;

function clip(value) {
  let text;
  try {
    text = typeof value === 'string' ? value : JSON.stringify(value, null, 1);
  } catch {
    text = String(value);
  }
  return text && text.length > MAX_EVIDENCE_CHARS ? `${text.slice(0, MAX_EVIDENCE_CHARS)}…` : text;
}

export class Findings {
  constructor(seed) {
    this.seed = seed;
    this.items = [];
    this.keys = new Map();
    this.checks = 0; // assertions evaluated (pass or fail)
    this.scenario = 'setup';
    this.rooms = new Map(); // room id -> scenario that created it
  }

  /** Blames later global-invariant hits on the scenario that owns the room. */
  ownRoom(roomId, scenario = this.scenario) {
    if (roomId && !this.rooms.has(roomId)) this.rooms.set(roomId, scenario);
  }

  ownerOf(roomId) {
    return this.rooms.get(roomId) ?? 'unknown (not created by this run)';
  }

  /** once: a repeat of [key] is the same fact seen again, not a new occurrence. */
  add(severity, title, evidence, { scenario, key, once = false } = {}) {
    const dedupe = key ?? `${severity}|${title}`;
    const hit = this.keys.get(dedupe);
    if (hit) {
      if (!once) hit.count += 1;
      return hit;
    }
    const item = {
      severity,
      scenario: scenario ?? this.scenario,
      title,
      seed: this.seed,
      evidence: clip(evidence),
      count: 1,
    };
    this.keys.set(dedupe, item);
    this.items.push(item);
    return item;
  }

  fail(title, evidence, opts) {
    return this.add('fail', title, evidence, opts);
  }

  warn(title, evidence, opts) {
    return this.add('warn', title, evidence, opts);
  }

  info(title, evidence, opts) {
    return this.add('info', title, evidence, opts);
  }

  exception(title, evidence, opts) {
    return this.add('exception', title, evidence, opts);
  }

  /** Records a check; fails with evidence when [ok] is false. */
  expect(ok, title, evidence, opts) {
    this.checks += 1;
    if (!ok) this.fail(title, typeof evidence === 'function' ? evidence() : evidence, opts);
    return ok;
  }

  get failed() {
    return this.items.some((i) => i.severity === 'fail');
  }

  bySeverity(severity) {
    return this.items.filter((i) => i.severity === severity);
  }
}
