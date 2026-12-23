# 009 Group cup

Phase 4 of the social plan: a private cup for a group that plays together, so
one good evening leads to the next. No prizes that affect play, nothing for
sale, nothing public. Debated with Astra; (A) marks what came out of it.

**The game does not change.** No existing table, trigger, policy or function
is modified: not `create_room`, `start_game`, `finalize_voting` or
`finish_game`. Everything here sits beside them.

## Scope

In: create a cup, join with a code, play a room for a cup, standings, a
champion, finished cups.
Out (A): friend invitations to a cup, removing members, deleting a cup, chosen
lengths, chat, public cups, brackets, notifications, Shared-Device games.

## Rules

1. (A) A cup has a name (2 to 24 characters after trimming, no control
   characters), a code and an end: 14 days after creation, so the group gets a
   second weekend. The creator is an ordinary member.
2. At most 12 active members per cup and 5 running cups per account. Joining
   is possible until the end, with the code only. Code: same generator,
   alphabet and normalising as friend codes.
3. (A) The **host chooses the cup** for an online room, in the waiting room,
   from the running cups they are in. Off by default; can be changed or
   cleared until play starts, not after. One room, one cup.
4. A room is a **cup game** when it is finished, at least 3 of its rounds were
   finalized with at least 3 participant votes each, its last finalized round
   is before the cup's end, and at least 3 cup members count in it. A member
   counts when they joined the cup before the room's first round and took part
   in at least 3 of those rounds.
5. The members who count are ranked by their final score in that room, the
   same numbers as on the podium. Place 1 gets 3 cup points, 2 gets 2, 3 gets
   1, others 0. Equal scores share the higher place (two firsts get 3 each,
   the next is third). A final score of 0 gets 0 points.
6. (A) A member's **best 5 cup games** count, so missing an evening does not
   decide the cup. Equal totals share the place; there is no tie-breaker.
7. (A) Results are stored once per room and never recomputed. They are
   written when a member's Game Over screen asks for them, or when anyone
   opens the cup.
8. The first read after the end records what is still missing and then
   **settles** the cup: from then on nothing is added or changed. It does not
   matter when that read happens.
9. Everyone in first place with more than 0 points is champion, if the cup has
   at least 2 cup games. Otherwise there is no champion.
10. (A) Leaving ends access and future games; stored results stay and still
    count. Joining again with the code restores the same membership. A deleted
    account stays as an anonymous line.

Decided against (A): recording inside `finalize_voting` and new parameters on
`create_room` (gameplay first); a throttle on wrong codes (32^8 codes, about
10^12, already needs a signed-in account; friend codes have none either).

## Storage

- `cups (id, name, code unique, created_by -> auth.users on delete set null,
  created_at, ends_at, settled_at)`
- `cup_members (id, cup_id, user_id null -> auth.users on delete set null,
  joined_at, left_at)`, unique (cup_id, user_id)
- `cup_rooms (room_id primary key -> rooms on delete cascade, cup_id,
  chosen_at)`
- `cup_games (id, cup_id, room_id unique null -> rooms on delete set null,
  played_at)`: one per recorded cup game
- `cup_results (cup_game_id, member_id, place, points, primary key)`

RLS on, no policies, nothing granted to `anon` or `authenticated`, not in
Realtime. Lock order: account advisory lock, then the cup row. Never lock a
room row from here.

## RPC contract

All `security definer`, `search_path ''`, execute for `authenticated,
postgres, service_role`. Errors: `AUTH_REQUIRED` (28000); the rest P0001:
`INVALID_CUP_NAME`, `CUP_LIMIT_REACHED` (5 running), `CUP_FULL`,
`CUP_NOT_FOUND` (unknown code or id, ended when joining, or not a member; one
answer for all), `CUP_ROOM_LOCKED` (not the host, not waiting, not online).

- `create_cup(p_name text)` -> `{"id": "uuid"}`
- `join_cup(p_code text)` -> `{"id": "uuid"}`; already a member: same answer
- `leave_cup(p_cup_id uuid)` -> `{"status": "left"}`; also when already left
- `get_my_cups()` ->

```json
{
  "running": [{"id": "uuid", "name": "Friday", "ends_in_seconds": 90000,
               "members": 6, "games": 3, "place": 2, "champion": false}],
  "finished": []
}
```

  `place` is null while the cup has no games. Running: ends first, first.
  Finished: latest first, at most 20; `ends_in_seconds` 0. Cups I left are
  not listed.
- `get_cup(p_cup_id uuid)` ->

```json
{
  "id": "uuid", "name": "Friday", "code": "ABCD2345",
  "ends_in_seconds": 90000, "games": 3,
  "members": [
    {"id": "member uuid", "display_name": "Omar", "avatar_id": "a03",
     "is_me": false, "active": true, "played": 3, "points": 7, "place": 1,
     "champion": false}
  ]
}
```

  Members by place, then name. `place` null for a member without games.
  Deleted account: `display_name` and `avatar_id` null.
- `set_room_cup(p_room_id uuid, p_cup_id uuid)` -> as `get_room_cup`; null
  cup clears it. Host of a waiting online room only.
- `get_room_cup(p_room_id uuid)` -> for players of the room:

```json
{
  "cup": {"id": "uuid", "name": "Friday"},
  "is_member": true,
  "members_in_room": 4,
  "result": {"counted": true, "points": 3, "game_place": 1,
             "total": 7, "place": 2}
}
```

  `cup` null when the room has none (the rest then false, 0, null). `result`
  is null until the room is finished; `{"counted": false}` when it is
  finished but not a cup game or I do not count in it.

## App

- Entry (A): a "Cups" row at the top of the Friends screen, also with no
  friends. Home stays as it is.
- `/cups`: running and finished; "Create a cup" and "Join with a code" as
  sheets. `/cups/:cupId`: name, time left, standings, code with copy and
  share, a "How it works" text (rules 4 to 6 in plain words), leave (asks
  first and says results stay).
- (A) Share standings: a plain text message made from the current standings
  with the code.
- Waiting room, online: the host gets a "Play for a cup" row (hidden without
  running cups) that opens a picker; the others see which cup it is. It says
  so while fewer than 3 members are in the room.
- Game Over, online: one card, "Friday cup: +3 points, now 2nd", or that the
  game did not count and why it can happen; tap opens the cup.
- "Play again" keeps the cup: the new room gets the same cup once, silently
  skipped when that fails.
- Every cup call is optional for the game: a failure never blocks starting,
  playing or leaving a room.
- Analytics: `cup_created`, `cup_joined`, `cup_room_chosen`, `cup_viewed`;
  no ids, names or codes.

## Split

- Sol: migration `20261225000000_group_cup.sql`, pgTAP
  `group_cup_contracts.test.sql`, manifest.
- Sonnet: Dart layers (`lib/features/cups`), screens, waiting room row, Game
  Over card, l10n, tests.
