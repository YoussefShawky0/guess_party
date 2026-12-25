/** Runs at most `max` tasks at the same time; the rest wait their turn in order. */
export function gate(max) {
  let running = 0;
  const waiting = [];
  return async (task) => {
    if (running >= max) await new Promise((resolve) => waiting.push(resolve));
    else running += 1;
    try {
      return await task();
    } finally {
      const next = waiting.shift();
      if (next) next(); // hands its place over, so `running` stays the same
      else running -= 1;
    }
  };
}
