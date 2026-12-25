import { test } from 'node:test';
import assert from 'node:assert/strict';
import { gate } from '../lib/gate.js';

test('never more than max at once, everything runs, errors free the place', async () => {
  const run = gate(3);
  let now = 0;
  let peak = 0;
  const results = await Promise.allSettled(
    Array.from({ length: 20 }, (_, i) =>
      run(async () => {
        now += 1;
        peak = Math.max(peak, now);
        await new Promise((r) => setTimeout(r, 2));
        now -= 1;
        if (i % 5 === 0) throw new Error('x');
        return i;
      }),
    ),
  );
  assert.equal(peak, 3);
  assert.equal(now, 0);
  assert.equal(results.filter((r) => r.status === 'fulfilled').length, 16);
  assert.equal(await run(async () => 'later'), 'later');
});
