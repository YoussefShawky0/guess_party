# 007 Shared history between friends

Phase 2 of the social plan. Tapping a friend opens a screen with what the two
of you did together. The game itself does not change. No new tables: everything
is computed from rows the game already stores. Debated with Astra; the changes
that came out of it are marked (A).

## Scope

In: one read-only RPC, one screen, entry from the Friends list.
Out: Shared-Device games (extra seats have no account), notifications,
rankings between more than two people, challenges, share images.

## Rules

1. Only an accepted friend can be opened. Not friends, pending, blocked in
   either direction, unknown, null or myself: the same error `NOT_FRIENDS`.
2. A **shared round** is a round of an `online` room with
   `scores_finalized_at` set where both accounts have a `round_participants`
   row. A **shared game** is a `finished` online room with at least one shared
   round, also when the game was abandoned after it. Running rooms and
   waiting-room meetings are not counted. Never infer attendance from
   `is_online`, votes or presence.
3. Games from before the friendship count: both people were in them.
4. (A) A shared game is **comparable** only when both took part in every
   finalized round of that room; otherwise one of them had fewer chances to
   score. For comparable games compare `coalesce(score, 0)`: I am ahead, they
   are ahead, or level. This is head to head, not "won the game".
5. (A) **Identified**: shared rounds where the friend was the impostor and I
   voted for them, out of the shared rounds where they were the impostor.
   The friend's votes are never returned, not even as a count.
6. Date of a shared game: the latest `scores_finalized_at` among its shared
   rounds.
7. Recent games: the last 5, newest first (tie: room id).
8. Names and avatars are live, from `private.friend_person`; never the email.
9. A round whose impostor's account was deleted (`imposter_player_id` null)
   is still a shared round; it is nobody's impostor round.

## RPC contract

`public.get_friend_history(p_friend_id uuid) returns jsonb`
`language plpgsql stable security definer set search_path to ''`,
execute for `authenticated, postgres, service_role` only.

```json
{
  "friend": {"user_id": "uuid", "display_name": "Bob", "avatar_id": "a03"},
  "games": 7,
  "rounds": 24,
  "comparable_games": 6,
  "ahead_me": 3, "ahead_friend": 2, "level": 1,
  "identified": 3, "friend_imposter_rounds": 5,
  "last_played_at": "2026-12-20T18:00:00+00:00",
  "recent": [
    {"played_at": "2026-12-20T18:00:00+00:00", "category": "football_players",
     "shared_rounds": 3, "comparable": true, "my_score": 40, "friend_score": 30}
  ]
}
```

- No shared games: every number 0, `last_played_at` null, `recent` [].
- `my_score` and `friend_score` are null when `comparable` is false.
- Errors: `AUTH_REQUIRED` (28000), `NOT_FRIENDS` (42501).
- Invariant: `ahead_me + ahead_friend + level = comparable_games <= games`.
- Aggregate per shared round, then per room, then totals. Do not join votes
  or participants in a way that multiplies rows. No new index.

## Screen

`/friends/:userId/history`. Tapping a friend's row opens it; the row menu
stays as it is. The header comes from the RPC, so the route needs only the id.

- Two equal columns, me and the friend: avatar, name ("You" / "أنت" for me; two
  lines with ellipsis for the friend) and, under each, that person's number.
  Never one interpolated "4 - 2" string: bidirectional text can swap it.
- (A) 3 or more comparable games: the numbers are games with the higher score,
  titled "Who scored higher more often", tied games under it when not zero.
  Fewer: lead with the latest game instead, titled "Your first game together"
  (games = 1) or "Your latest game together": category, date, rounds and, if
  comparable, both scores under the names.
- "You spotted Bob as the impostor 3 of 5 times"; hidden when the friend was
  never the impostor.
- Totals: games together, rounds together.
- Recent games (when games > 1): category name, date, rounds; then both
  scores, or "Different rounds played" when not comparable.
- "Play together again" opens the existing create-room screen. It must not
  suggest that an invitation was sent.
- Empty: "You haven't finished an online round together yet", with the same
  button worded "Create a room".
- Loading, error with retry, pull to refresh. `NOT_FRIENDS` shows "This
  history isn't available" with a back button and no retry.
- Must hold in English and Arabic at 320 px wide, text scale 1.3, with
  20-character mixed-script names and three-digit scores.

## Split

- Sol: migration `20261223000000_friend_history.sql`, pgTAP
  `friend_history_contracts.test.sql`, `MIGRATION_MANIFEST.md`.
- Sonnet: Dart data layer, cubit, screen, route, DI, l10n en/ar, tests.
