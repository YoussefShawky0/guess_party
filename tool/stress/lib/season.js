// The first season starts on 2027-01-01 by the SERVER clock (Cairo day).
// settle_season and record_season_receipts compare against that fixed date, so
// before it nothing is paid and no season item can be bought. After it, a run
// that crosses Cairo midnight would pay a second daily opening in the middle of
// a check. So the economy scenario always fixes the clock of the THROWAWAY
// database: private.season_now() is replaced by a fixed instant inside the
// season and restored afterwards. Moving the season row would not be enough
// (the 2027-01-01 test is in the code).

export const SEASON_START = '2027-01-01';
export const FIXED_NOW = '2027-01-10 12:00:00+02'; // a Cairo noon, nine days into the season
// ends_on 2027-01-31 + 30 days is 2027-03-02: from the next day on prices carry the 1.2x markup.
export const LATE_NOW = '2027-03-15 12:00:00+02';

/** Pure: the SQL that fixes the clock. The instant is a constant of this file, never user input. */
export function fixedClockSql(instant = FIXED_NOW) {
  if (!/^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}[+-]\d{2}$/.test(instant)) throw new Error(`refusing an unexpected instant: ${instant}`);
  return `create or replace function private.season_now()
returns timestamptz
language sql volatile
set search_path to ''
as $$
  select timestamptz '${instant}';
$$`;
}

/**
 * Fixes the season clock on the throwaway database. Returns
 * { realDateBeforeSeason, set(instant), restore() }; always call restore in a finally.
 */
export async function openSeason(db, instant = FIXED_NOW) {
  const now = await db.one(`select ((private.season_now() at time zone 'Africa/Cairo')::date >= date '${SEASON_START}') as open`);
  const original = (await db.one(`select pg_get_functiondef('private.season_now()'::regprocedure) as def`)).def;
  const set = (at) => db.q(fixedClockSql(at));
  await set(instant);
  return {
    realDateBeforeSeason: !now.open,
    set,
    restore: async () => {
      await db.q(original);
    },
  };
}
