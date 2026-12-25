#!/usr/bin/env node
// After the run: node deadlocks.js <db.log> <results.json> <summary.md>
// Writes deadlocks.json next to results.json and appends "who blocked whom"
// to summary.md. Reads local files only; never fails the job by itself (the
// workflow's deadlock step and the harness do that).
import { readFileSync, writeFileSync, appendFileSync, existsSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { parseDeadlocks, groupByScenario, renderDeadlocks } from './lib/deadlocks.js';

const [logPath, resultsPath, summaryPath] = process.argv.slice(2);
if (!logPath || !resultsPath || !summaryPath) {
  process.stderr.write('usage: node deadlocks.js <db.log> <results.json> <summary.md>\n');
  process.exit(2);
}
try {
  const log = existsSync(logPath) ? readFileSync(logPath, 'utf8') : '';
  const results = existsSync(resultsPath) ? JSON.parse(readFileSync(resultsPath, 'utf8')) : {};
  const deadlocks = parseDeadlocks(log);
  const groups = groupByScenario(deadlocks, results.scenarios);
  writeFileSync(join(dirname(resultsPath), 'deadlocks.json'), JSON.stringify({ total: deadlocks.length, groups, deadlocks }, null, 2));
  appendFileSync(summaryPath, `\n${renderDeadlocks(groups)}`);
  process.stdout.write(`${deadlocks.length} deadlock reports in ${groups.length} groups\n`);
} catch (error) {
  process.stderr.write(`deadlock summary failed: ${error.stack ?? error}\n`);
}
