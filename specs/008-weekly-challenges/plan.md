# 008 Weekly challenges

Phase 3 of the social plan: a reason to come back every week and to bring the
group. The game itself does not change: same rounds, same scores. No prize
that affects play, nothing for sale. Debated with Astra; (A) marks what came
out of it.

## Scope

In: three challenges a week (the same three for everyone), progress computed on
the server, a row on Home, a screen, a line on Game Over, a weekly streak.
Out: push notifications, friend rankings (phase 4 is the group cup), coins,
prizes, purchases, Shared-Device games (they belong to a device, not a person).

## Rules

1. A week runs from Saturday 00:00 to the next Saturday 00:00, Africa/Cairo.
   Each boundary is converted to `timestamptz` on its own (daylight saving: a
   week is not always 168 hours); intervals are half open. The server decides
   the week and the time left, never the phone.
2. (A) A **qualifying round** is a finalized round (`scores_finalized_at` set)
   of an online room where I am a participant, I voted, and at least 3
   participants voted. Skipping votes earns nothing. The room may still be
   running; its status does not matter. The round belongs to the week of its
   `scores_finalized_at`.
3. (A) A **qualifying game** is a room with at least 3 of my qualifying
   rounds. It belongs only to the week of the third one, whatever happens to
   the room later.
4. Metrics, for one week:
   - `play_rounds`: qualifying rounds.
   - `play_games`: qualifying games.
   - `play_categories`: distinct room categories among qualifying rounds.
   - `spot_impostor`: qualifying rounds where I voted for the impostor.
   - `score_points`: points from qualifying rounds as `finalize_voting` gives
     them: 10 for a vote on the impostor, 20 as an impostor who was not caught
     (caught = the single highest vote count, no tie).
   - `games_with_friend`: qualifying games where an accepted friend also took
     part in at least 3 of the same qualifying rounds.
   - `different_players`: distinct other accounts that took part in my
     qualifying rounds.
   - `different_friends`: distinct accepted friends among those accounts.
5. (A) The three challenges of a week. `i` = weeks since Saturday 2026-12-19
   (i = 0 that week; use floor so it also works before it):
   - Play, by `i mod 3`: `play_rounds` 5, `play_games` 2, `play_categories` 2.
   - Skill, by `i mod 2`: `spot_impostor` 2, `score_points` 30.
   - Together, by `(i + floor(i/3)) mod 3`: `different_players` 3,
     `games_with_friend` 1, `different_friends` 2.
   No group repeats two weeks in a row. The choice lives in one private
   function of the week start. Later changes must keep old weeks unchanged by
   branching on the week.
6. (A) Two of the three done keep the streak; all three is a **perfect week**.
7. (A) What was earned is never taken away. An earned challenge is stored as
   (account, week, key); removing a friend or a deleted account does not undo
   it. Rows go only with their owner's account.
8. Who stores it: the RPC the app calls, for the current week and the 4 weeks
   before it, so a week finished without opening the app is still found later.
   Decided against a trigger on `rounds`: nothing here may slow down or break
   finalizing a round.
9. Progress is capped at the target; an earned challenge always shows as full.
10. **Streak**: weeks in a row with 2 or more earned, ending with last week,
    plus this week when it already has 2. An unfinished current week does not
    break it. Look back at most 52 weeks.

## Storage

`public.weekly_challenge_results (user_id -> auth.users on delete cascade,
week_start date, challenge_key text, earned_at timestamptz default now(),
primary key (user_id, week_start, challenge_key))`. RLS on, no policies, all
revoked from `anon` and `authenticated`. Not in Realtime.

## RPC contract

`public.sync_my_weekly_challenges() returns jsonb`: volatile, security
definer, `search_path ''`, execute for `authenticated, postgres,
service_role`. It writes only `weekly_challenge_results` rows of the caller,
with `on conflict do nothing`, and takes no room or account lock.

```json
{
  "week_start": "2026-12-19",
  "ends_in_seconds": 262800,
  "streak": 2,
  "earned_count": 1,
  "challenges": [
    {"key": "play_rounds", "progress": 4, "target": 5, "earned": false},
    {"key": "spot_impostor", "progress": 2, "target": 2, "earned": true},
    {"key": "different_players", "progress": 0, "target": 3, "earned": false}
  ],
  "newly_earned": ["spot_impostor"]
}
```

- Order: play, skill, together. `newly_earned`: keys of the current week that
  this call stored, in the same order; so each is announced once.
- `earned_count` counts the current week's earned challenges, also ones an old
  app does not know. The app skips unknown keys.
- Error: `AUTH_REQUIRED` (28000).

## App

- Home (A): one compact tappable row "Weekly challenges, 1 of 3, 2 days
  left", above Create Room, where a late arrival moves no button. Hidden while there is no data or on
  failure; it never blocks or moves the primary actions. Refreshed when Home
  is shown again, the same way the other Home extras are.
- Screen `/challenges`: the three with progress bars; streak; which rounds count; "Finish 2 of the
  3 every week to grow your streak"; time left; perfect week message when all are done,
  with "New challenges on Saturday"; button "Create a room and invite
  friends" to the existing create-room screen. Loading, error with retry,
  pull to refresh.
- Game Over, online only: one card listing `newly_earned`. Nothing when empty
  or on failure. Never shown in Shared-Device Mode.
- Analytics: `challenges_viewed`; `challenge_completed` with the key only,
  once per key in `newly_earned`.
- One repository method; whoever calls it first gets `newly_earned`. Home and
  the screen must not lose it: if they receive a non-empty list they show the
  same short confirmation.

## Split

- Sol: migration `20261224000000_weekly_challenges.sql`, pgTAP
  `weekly_challenges_contracts.test.sql`, manifest.
- Sonnet: Dart layers (`lib/features/challenges`), Home row, screen, Game Over
  card, l10n, tests.
