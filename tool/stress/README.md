# Server stress and attack harness

Plays real Guess Party games against a **throwaway local Supabase stack** inside
a GitHub Actions runner, races the server, attacks it, and checks the database
after every step. Workflow: `.github/workflows/server-stress.yml`.

## Safety

- Every URL (API, realtime, database, each single request) passes
  `assertLocalUrl` in `lib/env.js`: only `127.0.0.1` and `localhost` are
  accepted (look-alikes such as `127.0.0.1@evil.co`, `localhost.evil.co`,
  `127.0.0.1.nip.io`, `[::1]` are refused; see `test/env.test.js`).
- URLs and keys come only from `supabase status -o env` printed on the runner
  (`STRESS_STACK_ENV` points at that file). No secrets, no hosted project.
- The free-plan project is never touched; `supabase/config.toml` is unchanged.

## Accounts and sessions

GoTrue's local sign-in rate limits (CLI defaults) cannot carry hundreds of
clients, and changing `config.toml` would affect the hosted project. So users
are created with the local service key (`auth.admin.createUser`, same metadata
keys as the app), and their access tokens are signed with the local
`JWT_SECRET`, exactly like GoTrue's. Every run also signs in a small sample
through GoTrue for real (3 anonymous guests, 2 password users) and records the
path used (`results.json` → `auth`). If `JWT_SECRET` is missing or PostgREST
or Realtime refuses a minted token, the run stops at once with that reason
(the summary lists the variable names `supabase status` printed). It does not
crawl through rate-limited sign-ins.

## Run

```bash
# inside the runner (the workflow does this)
supabase start --exclude edge-runtime,imgproxy,logflare,mailpit,postgres-meta,storage-api,studio,supavisor,vector
supabase status -o env > /tmp/stack.env
cd tool/stress && npm ci && STRESS_STACK_ENV=/tmp/stack.env node run.js
```

Environment (all clamped): `STRESS_PROFILE` `pr`|`full`, `STRESS_ROOMS` (e.g.
`5,20,40`), `STRESS_PLAYERS` (`4-10`), `STRESS_MINUTES` per step, `STRESS_SEED`,
`STRESS_RACE_REPS`, `STRESS_DEADLINE_MIN`, `STRESS_OUT`. Pull requests use the
small profile: steps of 2 and 5 rooms for 45 s each, one repetition per race,
a 270 s harness deadline inside a 10 minute job.

**Budget of the pull request profile.** The deadline stays at 270 s. Recent pull
request runs (before these scenarios) spent about 105 s in the harness step and
4 min 50 s in the whole 10 minute job, so there is room. The added scenarios
cost, counted in HTTP calls (estimated by reading the code, not yet measured on a
runner; the summary table prints the real number per scenario in its `calls`
column): about 400 for `abuse: season, rewards, social, cup and terms RPCs`
(22 account sign-ups included), about 110 for `economy` (6 sign-ups), and about
340 for the four `limits:` scenarios once their migration exists. Whatever the
real numbers are, a run that hits the deadline is now INCOMPLETE and fails, so
a too small budget shows up at once instead of silently skipping scenarios.

## Verdict

`PASS`, `FAIL` or `INCOMPLETE` (`results.json` → `verdict`, first line of
`summary.md`, exit code 1 for the last two). A mandatory scenario, repetition or
load step that was not run because the deadline came is **INCOMPLETE**: it is
listed under "Left out", never a pass. A scenario that does not apply to this
checkout (its migration is not in `supabase/migrations`) is listed as
`skipped (not applicable)` with the reason and a warning; it is not incomplete.
At least one real anonymous (guest) sign-in through GoTrue plus one
authenticated RPC with that real token must succeed, or the run fails.

Locally without Docker only `npm run check` and `npm test` work (pure
functions: guard, seeded RNG, JWT, metrics, leak scanner, capacity maths, report).

## What each scenario proves

**Games** (`scenarios/games.js`, `lib/game.js`, `lib/app.js`): rooms of 4-10
clients play whole games like the app. That means a cup, a friend request and a
friend invite, create_room or create_rematch, join, set_room_cup, start_game,
get_round_for_player_v2, hints, chat with a question and its answer, votes,
advance, finalize, the next round, finish, and then Game Over (get_room_cup,
sync_my_weekly_challenges, get_my_stats) and the rematch. Clients keep the app's
real rates: the 25 s heartbeat plus mark_stale(90), the 10 s waiting-room poll,
the same realtime channels, and the same reactions. Each round_revisions event
triggers a 4-call snapshot, a rooms event triggers a round follow, and a chat
insert triggers a username select. Realtime canaries: the host's lobby must
receive every join, and every game screen must receive the rooms UPDATE that
start_game makes. (Heartbeats no longer produce an event: since 20261229000000
they go to `private.player_presence`.) A missing canary fails the run unless a
realtime limit is visibly hit. A load step in which no game finishes fails,
and realtime players UPDATEs that change only `last_seen_at` (heartbeat
echoes) must be 0. Every RPC response the harness reads is parsed by
`lib/shapes.js` against the SQL that builds it, so a wrong shape fails at once
with the JSON it got. Every HTTP retry is replayed once: create_room,
create_rematch, join, respond_rematch_invite, start_game, the vote upsert,
finalize_voting, create_next_round and finish_game. The replay must change
nothing.

**Races** (`scenarios/races-*.js`). Each race runs 10 times in full runs:
- 10 votes at the instant of finalize. The votes are snapshotted right after
  finalize returns, and a later vote row is a failure: it was written into a
  finalized round and never scored. Timestamps are not compared:
  `votes.created_at` and `scores_finalized_at` are both the transaction start.
- Heartbeats at the instant of finalize. This probes the lock-order inversion:
  a players row then the rooms row, against the rooms row then the players
  rows.
- Two finalizes, advance + finalize, create_next_round twice, start twice with
  a late join.
- Many joins for the last seat, the same name twice, and join while start.
  Zero-width and RTL-override names are reported as look-alike warnings.
- Host leaves during a phase change, everyone leaves, mark_stale from every
  member at once, and leave/join loops.
- delete_current_account mid-round by a guest, the host and the imposter.
- Rematch twice, two invites accepted at once (and one accepted twice),
  join_cup for the last place, and chat over the rate limit. A double
  send_chat_message and a double create_cup must each give one row and the
  same id.

**Wrong-code limit** (`scenarios/limits.js`, fresh accounts each, over real
HTTP): a wrong code keeps the code, message and HTTP status of a raised P0002
(500, compared with get_vote_state's ROUND_NOT_FOUND); the 11th is HTTP 429
`TOO_MANY_ATTEMPTS`; 30 parallel wrong codes get at most 10 answers and the
stored count equals them; the right code still joins after 9 misses; another
account is not limited; a limited account can still accept a friend invite.

**Abuse** (`scenarios/abuse-*.js`):
- Every RPC is called with no login, by a stranger, by a member of another
  room, by players who left before and during a round, and by a non-host. It
  is also called in the wrong phase, with nulls, with 200 000-character,
  zero-width, RTL-override, NUL and SQL-looking strings, with bad uuids, and
  with out-of-range numbers.
- The season, rewards, friend, block, report, cup, terms and presence RPCs
  (`scenarios/abuse-more.js`): `sync_my_season`, `buy_season_item`,
  `set_my_road`, `set_my_extras`, `get_friend_album`, `get_my_rewards`,
  `set_my_frame`, `set_my_flame`, `report_player`, `block_room_player`,
  `block_user`, `unblock_user`, `remove_friend`, `accept_terms`,
  `get_my_terms_version`, `get_minimum_app_version`, `leave_cup`,
  `mark_stale_players_offline`, `respond_friend_request`,
  `send_friend_request_by_code`, `join_cup`, `respond_friend_room_invite`,
  `respond_rematch_invite`, `create_cup`. With no login, a stranger and a member
  of another room each call is refused with the message its last SQL definition
  raises, and the watched tables keep the same hash. A member then sends nulls,
  200 000-character, zero-width, direction-override, NUL and SQL-looking text,
  bad uuids, out-of-range numbers and bad booleans, one field at a time; a
  success is a failure unless the function accepts it by design (no-op
  `remove_friend`, `unblock_user`, the public minimum version). Also: terms,
  report limit (5 an hour), blocks, friend requests to someone who blocked me,
  expired and declined invites, cup limit (5) and the stale cleanup never taking
  a fresh player offline.
- Economy (`scenarios/economy.js`): wrong, null, negative, too large and old
  prices; unknown and unsellable items; not enough coins; two parallel buys of
  one item with coins for one; two parallel buys of two items with coins for
  one; 20 parallel syncs pay the daily opening once; frames, extras, flame,
  fallback avatars and roads that are not owned; the album of a stranger, of
  nobody, of oneself and of a blocked person (also with a friendship row left
  behind), and the 1.2x price 30 days after the season (an old-price buy is
  refused, the new price buys). The season starts on 2027-01-01 by the server
  clock and a run could cross Cairo midnight, so the scenario always replaces
  `private.season_now()` of the throwaway database by a fixed instant (inside
  the season, later one after the season) and restores it afterwards.
- Pre-launch limits (`scenarios/prelaunch-limits.js`, needs
  `20270109000000_pre_launch_limits.sql`; reported as skipped until it exists):
  20 hint or vote changes per player and round answer HTTP 429
  `TOO_MANY_CHANGES` (SQLSTATE PT429) while identical repeated upserts succeed
  and leave `round_revisions` alone; 60 online transitions in 10 minutes answer
  429 while going offline always works; 30 new rooms an hour
  (`create_room` + `create_rematch` together) answer 429 `TOO_MANY_ROOMS`, a
  repeated request id is neither refused nor counted; a waiting-room host silent
  for 100 s is not removed by a member calling with 60. Normal bots stay below
  these: a host account makes at most 10 rooms before its crew is replaced, a
  load step fails if one account made more, and a heartbeat every 25 s is 24 a
  window.
- Direct REST reads on every public table (no rows outside the caller's
  rooms, no live round, no other player's live vote). Direct REST writes on
  every table and column (insert, update per column, delete). Each table's
  checksum must not change.
- A GraphQL probe.
- Realtime: a stranger and a member of another room subscribe to every
  published table, unfiltered and filtered on the victim room, and to the
  app's own topics (`room_details_<room>`, `chat_messages_<round>`), while the
  victim plays a round.
- Numbers for 150 channels on one socket, broadcast spam into a room's topic,
  and room-code guessing. Codes are 6 digits, 100000-999999 (900 000), from
  Postgres `random()`. An account gets 10 wrong codes per 10 minutes, then
  every call answers `TOO_MANY_ATTEMPTS` (429). The summary gives the expected
  time for one account to hit any room and a waiting room: (900001 /
  (rooms + 1)) / guesses per second, where the rate is the lower of the
  measured answered rate and 10 per 600 s, with the room counts sampled during
  the window. `ROOM_ALREADY_STARTED` and `ROOM_FULL` count as hits, since they
  confirm a code exists; `TOO_MANY_ATTEMPTS` is neither a hit nor a miss. More
  than 10 misses for the guessing account fails the run.

**Leak scanner** (`lib/leaks.js`, `lib/verdicts.js`): every realtime payload
any client receives is checked as it arrives. It looks at fields and timing,
not raw text, because the imposter's id is an ordinary player id.
- Immediate failures:
  - any `rounds` row before results;
  - an `imposter_player_id` outside results;
  - any `round_participants` payload;
  - a non-empty `rooms.used_character_ids`.
- Judged against the database at each step:
  - the word (character id or name) reaching the imposter or a non-member
    before finalization;
  - another player's vote before results;
  - any payload about a room the receiver never joined.

**Invariants** (`lib/invariants.js`, SQL, after every scenario and load step):
- One round per room and number. Numbers are contiguous and match
  `current_round`.
- Exactly one imposter per round, and the imposter is a participant (at least
  4 participants).
- At most one vote per voter and round, none for self, both players are
  participants (late votes: see the races).
- Scores equal finalize_voting's exact rule (unique top, ties, offline voters
  still counted).
- Online players never exceed max_players.
- Every living room has exactly one online host, who is a member, and
  `rooms.host_id` agrees.
- No word is repeated in a room before the pool is used up, and no word comes
  from another category.
- `used_character_ids` stays `[]`.
- Phase and finalization agree.
- The chat rate limit holds (at most 5 messages per player in any 10 s), and
  chat rows belong to their room.
- Cups have at most 12 members, and points and places follow the scores. Cup
  games equal the qualifying games the harness played.
- Every weekly-challenge award has its metric at or above its target.
- `pg_stat_database.deadlocks` does not grow. Each step's deadlocks carry the
  normalised statement pairs (who blocked whom) parsed from the db container
  log, and `deadlocks.js` groups the whole run by scenario in the summary.
- No request returns a server fault. PostgREST sends P0002 (and P0001) as HTTP
  500; a wrong room code is answered with that same body and status. A body
  with P0001/P0002 and an UPPER_SNAKE message (`ROOM_NOT_FOUND`) is a business
  refusal: it is counted and reported once as a warning. Any other 5xx
  (XX000, 40P01, 57014, 502/503/504) fails. `TOO_MANY_ATTEMPTS` is a 429, an
  ordinary refusal.

Deleting an account cascades that player's votes and nulls
`rounds.imposter_player_id` by design (migration 20260718211146). So in rooms
where a race deleted an account, the score and imposter invariants are listed
as **scoped exceptions**, never silently skipped. There is no allowlist and no
expected-failure list: a known bug fails the run with its seed, scenario and
evidence.

**Numbers** (reported, never pass/fail):
- p50/p95/p99 per call, error codes and egress bytes;
- realtime messages per room per minute (in total and by table), realtime
  delay p95, and channel failures;
- database size growth per game, and peak and per-role connections.

From these, the summary derives the free plan:
- rooms and players at the same time (200 connections, 100 messages/s);
- games a month (2 million messages, 5 GB egress);
- games until the 500 MB database is full.

The arithmetic is shown. Bots compress the action, so time-driven traffic
(heartbeats, polls) is scaled to a human game of 12.5 minutes (5 rounds of
60 s hints, 60 s voting and 30 s results). **Runner speed is not the hosted
server's speed.**

## Results

The `server-stress-<run>` artifact contains:
- `results.json`;
- `summary.md`, which is also written to the job summary;
- the db, kong, realtime, auth and rest container logs;
- `deadlocks.log`, `deadlocks.json` (parsed pairs), `db-errors.log`,
  `kong-5xx.log` and `realtime-errors.log`.

To reproduce a failure, rerun the workflow with the same seed. The seed fixes
every harness choice, but not the server's own `random()` (imposter, word,
room code).

## Not covered

- The hosted server's speed and network.
- Shared-Device gameplay (only the refusal of local-only RPCs in online rooms
  is tested).
- Flutter UI timing, background and resume, and the app's own retry and
  backoff. These are modelled, not executed.
- Timer-driven phase ends. Bots advance early; it is the same RPC.
- Realtime leak rules on `rounds` and `votes`: those tables are no longer
  published (checked every run), so the rules only fire if they come back.
- Storage, edge functions and email.
- Plan enforcement and billing. Quotas are estimated from counts.
