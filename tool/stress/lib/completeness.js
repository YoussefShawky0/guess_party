// Helpers for an honest verdict: scenarios that only apply once a migration
// exists, and the proof that a real guest session reached the server.
import { existsSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

export const MIGRATIONS_DIR = join(dirname(fileURLToPath(import.meta.url)), '..', '..', '..', 'supabase', 'migrations');
export const LIMITS_MIGRATION = '20270109000000_pre_launch_limits.sql';

/** True when [file] is in the migrations folder (the throwaway stack applies every file there). */
export function migrationPresent(file, dir = MIGRATIONS_DIR) {
  return existsSync(join(dir, file));
}

/** Thrown by a scenario that does not apply to this checkout. Not a failure, not incomplete. */
export class NotApplicable extends Error {
  constructor(reason) {
    super(reason);
    this.reason = reason;
  }
}

/** Wraps a scenario run so it is reported as skipped (with the reason) while its migration is absent. */
export function needsMigration(file, run, dir = MIGRATIONS_DIR) {
  return async (ctx, rng, rep) => {
    if (!migrationPresent(file, dir)) throw new NotApplicable(`needs migration ${file}, which is not in supabase/migrations`);
    return run(ctx, rng, rep);
  };
}

/**
 * At least one real guest sign-in (GoTrue, anonymous) must have been used
 * with an authenticated RPC. Returns a problem text, or null when proven.
 */
export function realSignInProblem(auth) {
  const real = auth?.realSample;
  if (!real) return 'no real sign-in sample was recorded';
  if (!(real.anonymous >= 1)) {
    return `no real guest sign-in plus authenticated RPC succeeded (${real.anonymous ?? 0} of 3; errors: ${(real.errors ?? []).join('; ') || 'none'})`;
  }
  return null;
}

/** Counts the HTTP calls made so far (all labels). */
export function callCount(metrics) {
  let n = 0;
  for (const c of metrics.calls.values()) n += c.n;
  return n;
}
