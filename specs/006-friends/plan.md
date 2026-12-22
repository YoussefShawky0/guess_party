# 006 Friends

Players keep the people they play with: add them after an Online game or by
friend code, see them in one list, invite them to a waiting room, and block
someone. The game itself does not change.

## Scope

In:

- A friend code per account (guests included).
- Friend requests from Game Over (Online Mode only) and by code.
- Friends screen: my code, incoming and sent requests, friends, blocked people.
- "Invite friends" in the waiting room; the invite shows on Home while the app
  is open.
- Remove, block and unblock.

Out: push notifications, "online now" status, web links, friend chat, history
between friends, Shared-Device Mode (its extra players have no account).

## Rules

1. Supabase is authoritative. All writes are SECURITY DEFINER RPCs with
   `search_path ''`; clients get SELECT only where Realtime needs it.
2. Names and avatars are never stored or sent as arguments. One private helper
   derives them live from `auth.users.raw_user_meta_data` (`display_name`, then
   `username`; `avatar_id` matching `^a[0-9]{2}$`, else null). A missing name,
   or one outside 2-20 characters, becomes a neutral fallback of 2-20
   characters. The email is never used.
3. Friend code: 8 characters from `ABCDEFGHJKLMNPQRSTUVWXYZ23456789`, unique,
   permanent, matched without case, spaces or dashes. Created on first need, on
   the server, also for a target who still has an old app version.
4. Requesting someone who already requested me accepts their request.
   Repeating a request does nothing and answers `sent`. Requesting a friend
   answers `accepted`.
5. A player can be added from a room only if both have a player row in that
   same Online room. Presence does not matter: people on Game Over are often
   marked offline.
6. Blocking removes the friendship and any request, and cancels pending room
   invites both ways. The app never tells a blocked person: their request
   answers `sent`, but nothing is stored and nothing reaches the blocker.
   Accepted limit: they can infer it, because no sent request appears.
   Requesting someone I blocked raises `UNBLOCK_FIRST`.
7. Limits: 200 friends each, 50 pending outgoing requests.
8. Room invites: caller and invitee are friends, caller is an online member of
   the room, the room is `online` and `waiting`. While a pending or declined
   invite exists for that room and person, inviting again does nothing. An
   expired pending invite is replaced by one with a new id. Someone already
   online in the room is not invited (no-op).
9. Accepting goes through `join_room`, called once, so capacity and status
   rules stay in one place. Under the room lock the server first picks the
   name: the invitee's existing name in that room if they have a row, else
   their profile name, with a numeric suffix within 20 characters if taken.
10. Invites older than 30 minutes, or whose room is no longer waiting, are not
    listed and cannot be accepted. No trigger on `rooms`: this is filtered on
    read and checked again on accept.
11. Deleting the account deletes its code, friendships, blocks and invites, in
    both directions. The other person's data stays.
12. Lock order: room lock (`private.lock_room`), then both accounts in UUID
    order, then the invite row. Every relationship write takes the two account
    locks before it reads blocks, friendship or limits. Nothing takes a room
    lock while holding account locks.

## Database contract

Tables, all RLS enabled, all revoked from `anon` and `authenticated` unless
stated, all user references cascading from `auth.users`:

- `profiles (user_id, friend_code, created_at)`
- `friendships`: ordered pair, `requested_by` one of the two, `status`
- `user_blocks (blocker_id, blocked_id)`
- `friend_room_invites (id uuid pk, room_id, inviter_id, invitee_id, status
  pending|accepted|declined|cancelled, created_at, responded_at)`, cascading
  from `rooms` too. In the Realtime publication; `authenticated` may SELECT,
  policy: invitee only. Cancelling is an UPDATE, not a DELETE.

RPCs, executable by `authenticated` (plus `postgres`, `service_role`) only.
Private helpers are not executable by clients.

| RPC | Returns |
|---|---|
| `get_friends_overview()` | `{me, friends[], incoming[], outgoing[], blocked[]}`; creates my code if needed |
| `send_friend_request_by_code(p_code text)` | `{"status": "sent" or "accepted"}` |
| `send_friend_request_to_player(p_player_id uuid)` | same |
| `respond_friend_request(p_user_id uuid, p_accept boolean)` | void |
| `remove_friend(p_user_id uuid)` | void; also cancels my sent request; no-op if nothing exists |
| `block_user(p_user_id uuid)` / `unblock_user(p_user_id uuid)` | void, idempotent |
| `get_room_friend_relations(p_room_id uuid)` | `[{player_id, relation}]`, without me; members only |
| `invite_friend_to_room(p_room_id uuid, p_friend_id uuid)` | void |
| `get_my_room_invites()` | `[{id, room_id, expires_in_seconds, inviter: person}]`, newest first |
| `respond_friend_room_invite(p_invite_id uuid, p_accept boolean)` | `{room_id, username}`, or null when declined |

- `person`: `{user_id, display_name, avatar_id}`. `me` is a person plus
  `friend_code`; nobody else's code is ever returned.
- `relation`: `none`, `outgoing`, `incoming`, `friends`, `blocked` (only for a
  block I made; if they blocked me it is `none`).
- `expires_in_seconds` is relative, so a wrong phone clock does not matter.

New errors: `FRIEND_CODE_NOT_FOUND`, `CANNOT_ADD_SELF`, `FRIEND_LIMIT_REACHED`
(friends or sent requests), `FRIEND_REQUEST_NOT_FOUND`, `NOT_FRIENDS`,
`UNBLOCK_FIRST`, `INVITE_EXPIRED` (too old or room no longer waiting). Reused:
`AUTH_REQUIRED`, `INVITE_NOT_FOUND`, `PLAYER_NOT_FOUND`, `ROOM_NOT_FOUND`,
`ROOM_MEMBER_REQUIRED`, `ONLINE_ROOM_REQUIRED`, `ROOM_ALREADY_STARTED`,
`ROOM_FULL`.

## Client contract

`lib/features/friends/{data,domain,presentation}`. The contract commit fixes
the entities, `FriendsRepository`, the four cubits' states, constructors and
method signatures, their DI registrations, error codes and analytics events.

| Cubit | Where | DI |
|---|---|---|
| `FriendsCubit` | Friends screen; Home entry (request count) | `sl<FriendsCubit>()` |
| `RoomFriendsCubit` | Game Over | `sl<RoomFriendsCubit>(param1: roomId)` (String) |
| `InviteFriendsCubit` | waiting-room sheet | `sl<InviteFriendsCubit>(param1: roomId)` (String) |
| `FriendInvitesCubit` | Home only, one instance | `sl<FriendInvitesCubit>(param1: userId)` (String) |

- State holds what to draw. Actions return their result, so a view awaits,
  checks `mounted`, then shows a snackbar.
- Realtime is only a signal: every event refetches `get_my_room_invites()`.
  Cards disappear locally when `expiresIn` runs out. Home refreshes on resume.
- Requests have no Realtime; the count refreshes on Home load, on resume and
  after returning from Friends.
- Friends features failing must never affect Home, rooms or Game Over.
- Guests who have a friend get a nudge to the existing account-upgrade screen.
- Text in English and Arabic; layout works in RTL.

## Ownership

| Lane | Files |
|---|---|
| hard (Opus) | `supabase/**` |
| build-codex (Sol) | `lib/features/friends/data/**`, cubit bodies, `injection_container.dart`, `test/features/friends/{data,cubit}/**` |
| build-claude (Sonnet) | `lib/features/friends/presentation/views/**`, router, routes, Home, Game Over, waiting room, l10n, `test/features/friends/views/**` |
| lead | contract, review, live migration, merge, push |

## Constitution check

- Game flow: no phase, round or vote code changes. Waiting room and Game Over
  only gain optional widgets.
- Mode separation: hidden in Shared-Device Mode.
- Hidden information: no friend RPC reads rounds, roles or characters.
- Errors stay in flow as snackbars; `mounted` is checked after every await.
- Host migration and room cleanup: accepting uses `join_room`, unchanged.
