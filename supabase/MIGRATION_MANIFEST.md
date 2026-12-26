# Supabase Migration Manifest

## Authority

The canonical migration chain is deployable from a clean Supabase database and
is derived exclusively from the authoritative production exports supplied on
12 July 2026:

1. `full_schema_dump.sql` — schemas, functions, tables, defaults, constraints,
   indexes, triggers, RLS enablement, and policies.
2. Production routine-grant export — exact execution ACLs for `public` and
   `private`, including both `mark_stale_players_offline` overloads.
3. Production `supabase_realtime` publication export.
4. Read-only production table-ACL inventory captured after the initial clean
   reset exposed that the schema-only dump omitted table privileges.

The two confirmed information leaks in the production export are intentionally
corrected in the canonical schema:

- `Room members can view rounds legacy` is replaced by
  `Round participants can view completed rounds`.
- `Anyone can view votes` is replaced by
  `Participants can view authorized votes`.

## Canonical Order

| Migration | Responsibility |
|---|---|
| `20260712000100_production_schema.sql` | Complete production schema with corrected round/vote SELECT policies. |
| `20260712000200_routine_execution_grants.sql` | Exact production routine grants, with client access revoked by default. |
| `20260712000300_realtime_publication.sql` | Exact Realtime table membership; deliberately excludes `round_participants`. |
| `20260712195404_table_grants.sql` | Exact production table privileges for `anon`, `authenticated`, and `service_role`. |
| `20260713015743_fix_recursive_secret_state_rls.sql` | Replaces recursive round/vote SELECT policy joins with boolean-only private predicates while preserving the approved visibility rules. |
| `20261116000100_p0_privilege_hardening.sql` | Revokes direct writes from `anon`/`authenticated` (keeps only `players.is_online`/`last_seen_at` updates and `hints`/`votes` upserts), drops the open create/join and host direct-write policies, stamps `last_seen_at` server-side, and scopes players/rooms/hints SELECT to room members, and fixes hint writes (policies now use the `private.can_write_hint` definer helper because they previously joined RLS-hidden active rounds). Idempotent. |
| `20261116000200_member_stale_cleanup.sql` | Lets any online room member (not only the host) run both `mark_stale_players_offline` overloads, so a crashed host is marked offline and host migration / empty-room cleanup fire. Non-members get `ROOM_MEMBER_REQUIRED`. Idempotent; grants unchanged. |
| `20261116000300_timestamptz_columns.sql` | Converts the 7 remaining `timestamp without time zone` columns (`characters.created_at`, `hints.timestamp`, `players.created_at`, `rooms.created_at`, `rounds.phase_end_time`, `rounds.created_at`, `votes.created_at`) to `timestamptz` via `USING col AT TIME ZONE 'UTC'` (values were UTC wall-clock). Redefines the timer functions (`private.create_round_for_room`, `advance_to_voting`, `create_first_round`, `extend_local_role_reveal`, `finalize_voting`) to use `now()` instead of `timezone('utc', now())`, and `get_round_for_player`/`_v2` to return the column directly instead of `at time zone 'UTC'`. Idempotent (only alters columns still `timestamp without time zone`); takes `ACCESS EXCLUSIVE` locks with a 15s `lock_timeout`. |
| `20261222000000_friends.sql` | 006 Friends. Adds `profiles` (permanent 8-character friend code, created lazily on the server from pgcrypto `gen_random_bytes`), `friendships` (ordered pair, `pending`/`accepted`), `user_blocks` and `friend_room_invites` (`pending`/`accepted`/`declined`/`cancelled`; unique live invite per room and person). All RLS-enabled and revoked from `anon`/`authenticated`; `authenticated` may only SELECT its own `friend_room_invites`, which joins `supabase_realtime` (guarded, idempotent). All user references cascade from `auth.users`, invites also from `rooms`. Eleven `authenticated` RPCs (`get_friends_overview`, `send_friend_request_by_code`, `send_friend_request_to_player`, `respond_friend_request`, `remove_friend`, `block_user`, `unblock_user`, `get_room_friend_relations`, `invite_friend_to_room`, `get_my_room_invites`, `respond_friend_room_invite`) and postgres-only helpers (`private.lock_friend_accounts`, `friend_person`, `random_friend_code`, `ensure_friend_code`, `request_friend`). Lock order: room, accounts in UUID order (two-int4 advisory space, apart from `lock_room`), invite row. Accepting an invite calls the unchanged `join_room` once. Idempotent. |
| `20261223000000_friend_history.sql` | 007 Shared history. Adds the read-only `get_friend_history(uuid)` RPC for accepted friends, with shared finalized Online rounds in finished rooms, head-to-head scores when both played every finalized round, the caller's impostor identifications, and five recent games. Reuses `private.friend_person` for live names and avatars. Idempotent. |
| `20261224000000_weekly_challenges.sql` | 008 Weekly challenges. Adds the RLS-protected `weekly_challenge_results` table with no client access or Realtime publication, postgres-only Cairo calendar, rotation and metrics helpers, and `sync_my_weekly_challenges()` to award qualifying Online play up to four weeks back and report current progress and streaks. Awards cascade only with the owner. Idempotent. |
| `20261225000000_group_cup.sql` | 009 Group Cup. Adds `cups`, `cup_members`, `cup_rooms`, `cup_games`, and `cup_results` with RLS and RPC-only client access. Seven authenticated RPCs manage membership, waiting Online room choice, standings, and settlement. Results use finalized gameplay and are recorded on reads. Indexed deletion actions preserve recorded standings when rooms or accounts are deleted. Idempotent. |
| `20261226000000_category_icons.sql` | 010 Category icons. Adds `categories.icon`, the name of the drawing the app shows for a category (`other` by default, a plain lowercase name by check constraint), and names the twelve existing categories. Read-only for clients like the rest of the table. Apply before releasing an app that reads it. Idempotent. |
| `20261227000000_hide_word_from_imposter.sql` | 011 Hide the word from the imposter. Revokes client execution of the unredacted `get_round_for_player(uuid)` v1 (the app uses `_v2`). Moves the per-room word history from the member-readable `rooms.used_character_ids` (kept for old clients, now always `'[]'`) into `private.room_used_characters` (RLS on, no client grants, cascades with room and word). `private.create_round_for_room` and the non-definer `create_first_round` trigger call two postgres/service_role-only SECURITY DEFINER helpers (`private.pick_round_character`, `private.remember_round_character`), so every activation path (start_game, postgres, direct service_role update; `service_role` gets `USAGE` on `private`) can write it. Selection resets the history when fewer than two unused active words remain, then avoids the previous word when possible; after a reset the history holds only the new word. Backfills existing histories (non-uuid/missing ids skipped) under an `ACCESS EXCLUSIVE` lock on `rooms` with a 15s `lock_timeout`. Idempotent. |
| `20261228000000_chat_questions.sql` | 012 Chat questions. Adds nullable `messages.asked_player_id` (→ `players`, set null) and `messages.reply_to_id` (→ `messages`, set null), a check that they are not both set, and indexes on `reply_to_id` and `(asked_player_id, player_id, created_at)`. Replaces `send_chat_message(uuid,uuid,text)` with `(…, p_asked_player_id uuid default null, p_reply_to_id uuid default null)`: asks/replies only during `hints`, the asked player must be another participant of the round, a reply must answer a question asked to the sender in the same room and round (`42501 INVALID_CHAT_TARGET`), one ask per sender and target per 10s (`CHAT_RATE_LIMITED`); role-blind. `list_chat_messages` returns the two new columns last. Grants unchanged; reloads the PostgREST schema. Idempotent. |
| `20261229000000_backend_easy_fixes.sql` | 013 Backend easy fixes. Independent of 012 (no chat function or new `messages` column is touched). `finalize_voting` never pays the imposter the +10; `votes_check` (no self-vote, `23514`, mapped by the app) is re-added `NOT VALID` only where missing. Both `mark_stale_players_offline` overloads floor the window at 60 s (the app heartbeats every 25 s and passes 90; outside 15..3600 or null is still `INVALID_STALE_SECONDS`), read the greater of `players.last_seen_at` and `private.player_presence`, and the global overload locks each room in id order. Client votes and hints take `FOR SHARE` on their round through the definer `private.lock_round_phase` (invoker triggers `trigger_guard_vote_phase` / `trigger_guard_hint_phase`) and are refused with `42501 VOTING_PHASE_REQUIRED` / `HINTS_PHASE_REQUIRED` when the phase changed first; postgres and service_role writes only take the lock. A client UPDATE of players that changes only `last_seen_at` (the heartbeat) is stored in `private.player_presence` (RLS on, no client grants, cascades with the player) by `trigger_absorb_client_heartbeat` and the row is skipped, so it costs no Realtime message; joining, coming back and leaving still write players. `supabase_realtime` drops `characters`, `hints`, `rounds`, `votes` (guarded). Drops nine indexes only when their covering index exists and adds five foreign-key indexes. Player and cup names refuse control, bidi and zero-width characters and invisible-only names (`INVALID_USERNAME` / `INVALID_CUP_NAME`, checked on insert and on a changed name only). `create_rematch` skips players with a block either way. Index drops and the publication change use a 5 s `lock_timeout`. Idempotent. |
| `20261230000000_presence_lock_order.sql` | 014 Presence lock order. Fixes the deadlocks the stress harness found between client presence updates: `trigger_lock_rooms_before_presence` (`BEFORE UPDATE OF is_online … FOR EACH STATEMENT`, invoker, clients only) takes the advisory room lock of each of the caller's unfinished rooms in room id order through the definer `private.lock_caller_rooms` / `private.lock_user_rooms` before any row is locked, so the client path follows advisory → rooms → players like every RPC. `reconcile_room_after_presence_change` returns before locking a finished or Shared-Device room; the room-scoped `mark_stale_players_offline` returns 0 for a finished room; `delete_current_account` locks its unfinished rooms in id order first and no longer marks finished-room rows offline before deleting them. `set_room_cup` waits up to 250 ms for the room lock instead of `pg_try_advisory_xact_lock` (still `CUP_ROOM_LOCKED` when busy). `finalize_voting` and client votes/hints (through `private.lock_round_for_write`) refuse a finished room with `P0001 ROOM_FINISHED`; an already scored round still answers `already_finalized`. Grants and signatures unchanged. No table or data change. Idempotent. |
| `20261231000000_account_deletion_lock_order.sql` | 015 Account deletion lock order. `delete_current_account` locks the rounds of the caller's unfinished rooms after the room locks and before any players row (room -> rounds -> players, like `finalize_voting`), so it cannot deadlock with a vote or hint. Apply after 014. |

## Legacy SQL Mapping

Files under `doc/schemas/legacy/` are historical references only and must never be
applied after the canonical chain.

| Legacy file | Canonical disposition |
|---|---|
| `supabase_schema.sql` | Superseded by the authoritative production schema migration. |
| `enable_realtime.sql` | Superseded by the exact Realtime publication migration. |
| `add_time_sync_function.sql` | `get_server_time` definition is in production schema; exact grants are separate. |
| `fix_timezone_trigger.sql` | Superseded by authoritative functions/triggers. |
| `fix_round_duration_constraint.sql` | Superseded by authoritative room constraints. |
| `fix_round_and_hints.sql` | Superseded by authoritative schema, triggers, and policies. |
| `fix_votes_duplicates.sql` | Superseded by authoritative vote constraints/indexes. |
| `fix_votes_constraints.sql` | Superseded by authoritative vote constraints/indexes. |
| `fix_hints_duplicates.sql` | Superseded by authoritative hint constraints/indexes. |
| `fix_messages_chat.sql` | Superseded by authoritative message schema and policies. |
| `add_round_scoped_messages.sql` | Superseded by authoritative message `round_id`, constraints, and indexes. |
| `add_dynamic_categories.sql` | Superseded by authoritative categories table and room category constraint. |
| `remove_mix_category.sql` | Superseded by authoritative category/room constraints; data cleanup is not schema. |
| `enforce_room_capacity.sql` | Superseded by authoritative capacity function, trigger, and constraints. |
| `fix_player_presence_cleanup.sql` | Superseded by both authoritative stale-player RPC overloads. |
| `fix_host_migration_and_room_cleanup.sql` | Superseded by authoritative reconciliation functions and trigger. |
| `fix_rls_performance.sql` | Superseded by authoritative production policies plus the two security corrections. |
| `fix_votes_rls_policy.sql` | Superseded; its broad vote SELECT policy is intentionally not preserved. |
| `debug_queries.sql` | Excluded: diagnostics, not deployable schema. |

## Verification Contract

- `supabase/tests/database_contracts.test.sql` checks required tables/RPCs and
  rejects restoration of either broad SELECT policy.
- `supabase/tests/gameplay_security_contracts.test.sql` exercises authenticated
  RLS, host authorization, redaction, shared-device reveal access, capacity,
  uniqueness, self-voting, and score-finalization idempotency transactionally.
- `supabase/tests/presence_lifecycle_contracts.test.sql` exercises heartbeat
  freshness, deterministic host migration, former-host reconnect behavior,
  near-simultaneous presence changes, stale cleanup isolation, and empty-room
  completion transactionally.
- `supabase/tests/p0_privilege_hardening_contracts.test.sql` exercises the
  privilege hardening: no client score/host/room/username updates, server-side
  `last_seen_at`, no direct player/room inserts, no host writes to rounds or
  rooms, no anon reads, member-scoped players/rooms/hints reads, and
  regressions for hint/vote upserts and the create_room/join_room RPCs.
- `supabase/tests/member_stale_cleanup_contracts.test.sql` exercises member-driven stale cleanup: a non-host member marks a crashed host offline, host migrates to the oldest connected player, fresh players stay online, non-members / other-room members / offline former members get `ROOM_MEMBER_REQUIRED`, and the room finishes when the last online member is cleaned up.
- `supabase/tests/timestamptz_columns_contracts.test.sql` asserts no `timestamp without time zone` column remains in `public` tables, and that phase timers (first round, `advance_to_voting`, `extend_local_role_reveal`, `get_round_for_player_v2`) still yield correct absolute instants under a non-UTC session TimeZone.
- `supabase/tests/friends_contracts.test.sql` exercises the friends contract: RPC/helper/table ACLs (anon, signed-in guest), no direct access to the private tables, invitee-only invite rows, code matching, self/repeat/mutual requests, accept/decline/remove, Game Over requests while offline, non-member and Shared-Device refusals, limits, blocks in both directions (silent `sent`, `UNBLOCK_FIRST`, invite cancellation), relations, invite rules (declined no-op, expired replacement, started/full room, suffixed names within 20 characters, existing seat, accepting twice), live names/avatars, bad metadata, and account deletion on both sides. `database_contracts.test.sql` lists `friend_room_invites` in the exact Realtime membership.
- `supabase/tests/friend_history_contracts.test.sql` exercises the history RPC ACLs, authentication and friendship checks, exact empty response, shared attendance and room eligibility, score comparisons, caller-only impostor identifications, recent ordering and limits, and live friend metadata without email.
- `supabase/tests/weekly_challenges_contracts.test.sql` exercises RPC and result table ACLs, Cairo week boundaries and rotation, qualifying Online round and game metrics, friendship and scoring rules, one-time awards and backfill, streaks, and account deletion.
- `supabase/tests/group_cup_contracts.test.sql` exercises cup RPC JSON and errors, ACLs and Realtime exclusion, membership and host limits, game eligibility, podium and standings ties, best-five scoring, immutable results, settlement and champions, deletion, and cup list ordering.
- `supabase/tests/category_icons_contracts.test.sql` checks that every active category names a drawing, that the name cannot be a path, and that players can read but not change it.
- `supabase/tests/hide_word_contracts.test.sql` checks that v1 is not executable by clients, the private history table and helpers are unreachable, the imposter gets a null word from v2 in hints and voting while others get it, `rooms.used_character_ids` stays `[]` after rounds 1, 2 and a reset, round 1 through `start_game` as the authenticated host and through a direct `service_role` activation, no repeats until fewer than two words are left, resets never repeat the previous word and leave only the new word, and history cascades with the room.
- `supabase/tests/chat_questions_contracts.test.sql` checks the dropped 3-argument signature, grants, the both-set check, the old named 3-argument call, asking, per-target cooldown and its expiry, self-ask, outsider, a member outside the round, asking and replying at once, answering someone else's question, another round's question, a plain message, voting-phase refusals, muted senders hidden from the list, the new list columns, and `reply_to_id` set null on delete.
- `supabase/tests/backend_easy_fixes_contracts.test.sql` checks the presence table ACL, the new triggers and the `FOR SHARE` round lock, the exact Realtime list (also pinned in `database_contracts.test.sql`), dropped and added indexes, `votes_check`, helper ACLs, that a heartbeat writes no players row but stamps presence while coming back and leaving still write players, presence-aware stale cleanup with the 60 s floor and input errors on both overloads, late votes and hints refused with the mapped phase codes, unsafe and invisible player and cup names refused while an Arabic name with an emoji is accepted, block-aware rematch invites, and that an imposter's own vote never scores.
- `supabase/tests/presence_lock_order_contracts.test.sql` checks the room lock trigger's timing, level and column, helper security and ACLs, that postgres and service_role presence updates take no room lock, that a client heartbeat holds the advisory lock of each of the caller's unfinished rooms (in `pg_locks`) but not of a finished room or another user's room while still being absorbed, that a client can still leave an active room, and that votes, hints and `finalize_voting` in a finished room get `ROOM_FINISHED` while an already scored round answers `already_finalized` and postgres can still write. The concurrency itself is proven by the stress harness.
- Production table ACLs (before the P0 hardening migration) grant the Data API roles access to the exposed tables;
  RLS policies remain the row-authorization boundary. `round_participants` and
  `round_revisions` deliberately expose only `SELECT` to `authenticated` and no
  privileges to `anon`.
- `round_participants` is not in Realtime because the Flutter client does not
  subscribe to it; `get_round_for_player_v2` returns `participant_ids`.
- Existing migration files are immutable after deployment. Future changes must
  be added as new migrations created through the Supabase CLI.
