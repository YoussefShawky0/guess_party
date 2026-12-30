# Handover

For a new developer or a new AI session. It holds what the code does not say.
Last updated: 30 December 2026. History: [CHANGELOG.md](../CHANGELOG.md).

## 1. The game in one minute

Everyone gets the same word except the imposter. Players give hints, talk, then
vote. Two modes:

- **Online:** each player on their own phone. The server decides everything.
- **Shared device:** one phone passed round. It still needs a connection and an
  account. The database calls this mode `local`.

Android first. An iPhone build has never been made; it needs a Mac.

## 2. Read in this order

1. [Constitution](../.specify/memory/constitution.md): the rules that win over
   everything else.
2. [Design system](design-system/README.md): tokens, widgets, patterns, wording.
3. [Migration manifest](../supabase/MIGRATION_MANIFEST.md): what each server
   change does and why.
4. `specs/`: one folder per large feature, up to 013 (seasons).
5. [Store privacy answers](store/privacy-answers.md) and
   [player reports](store/player-reports.md).

`doc/` holds the notes of the first hardening phases (July 2026). Use it as
history.

## 3. Rules the owner has set

- Nothing pay-to-win. Coins are never sold. No random paid rewards.
- Players are 13 and older.
- Arabic is natural Egyptian, never forced jokes. Texts live in both ARB files.
- Built screens must equal the approved drawing. Compare side by side.
- Female characters wear a hijab with a small detail of their own.
- No religious themes: no Ramadan, mawlid or Eid seasons or items. No new season
  starts unless the owner asks for it.
- Season characters are original. No real players' faces, names or kits, and no
  ancient gods.
- Public rooms are postponed. The release pipeline (one-command upload,
  analytics, crash tool) is discussed last, at about 95%.
- Every migration on the live project needs the owner's yes, each time.

## 4. How the code is put together

- `lib/features/<name>/{data,domain,presentation}` with Cubits
  (`flutter_bloc`), `get_it` for wiring and `go_router` for pages.
- `lib/core/`: configuration, services, router. `lib/shared/design/`: the
  shared look.
- The game Cubit is split into small parts by job (loading, voting, ending,
  live streams). Add to the right part, not to the Cubit.
- Online truth: write to the server, then follow what it answers. A late answer
  must never undo a newer state; follow the existing round and version checks.
- After every `await`, check `mounted` or `isClosed`.
- Tests use hand-written fakes from `test/helpers/`, no mock library.
- Pictures come from drawings in `tool/art/*.js`. Change the drawing and export
  again; never edit a PNG.

### Things that surprise people

| Topic | What to know |
|---|---|
| Rewards | The server counts Online games only: at least 3 accounts and 3 finalized rounds. |
| Season | Starts and ends by the server's Cairo clock. The app must know a season's art: rows alone do not launch one. |
| Season receipts | Written when an online room finishes. An error there never stops the game, so check receipts, not only the final screen. |
| Words | A room avoids words it has used. A new room starts fresh, so friends can meet a word again the next evening. |
| Heartbeats | Stored in a private table, so they cost no Realtime messages. |
| Leaving the app | Never reported as offline, except after the last round's results. Other phones mark a silent player offline after 90 seconds, in the game only. The waiting room never does, so a host can go and send the room code. |
| Empty rooms | The server finishes a room when its last player goes offline. If everyone closes the app in the middle of a game, nobody is left to report it. A server job closes such rooms after 60 minutes (waiting) or 120 (in a game), once its migration is applied. |
| Minimum version | `private.app_minimum_versions` holds one x.y.z per platform; `0.0.0` blocks nobody. Compare versions, not build numbers: split APKs change them. Builds before 1.1.2 never ask. Raise it only when players can already get the newer build. |
| Launcher icon | One `activity-alias` per icon. The seven names are permanent: a phone may hold any of them after an update. Android closes the app when the icon changes. |
| Avatars and frames | An id a build does not know falls back to a safe picture, so old and new builds can share a room. |

## 5. How work is done

1. Plan, then have a second model attack the plan.
2. Write a short spec with the files, the behaviour and what done looks like.
3. Build in separate git worktrees, server and app apart.
4. Review the difference, run every check, compare with the drawing.
5. Open a pull request: Summary, Evidence, Merge Danger. Merge when all checks
   pass. No force-push, no rebase of shared branches.
6. Build, install over the old app, test on a phone.
7. Update the changelog, and this file when a rule or a state changes.

Checks before a pull request:

```powershell
dart format lib test
dart analyze lib test tool
flutter test --no-pub -j 4 -r failures-only
```

The suite can be split with `--total-shards 2 --shard-index 0` and `1`, in two
worktrees. Lines such as `ErrorHandler: Bad state` come from passing tests.

Server changes: a new file in `supabase/migrations`, a contract test in
`supabase/tests`, a line in the manifest. `backend-contracts` in CI must be green
before the same file is applied. Load tests run only on the throwaway stack of
`server-stress.yml`, never on the live project.

### Building an APK for testers

```powershell
flutter build apk --release --flavor development --split-per-abi --dart-define-from-file=config/development.online.local.json
```

- The configuration file is local and never committed.
- Raise the build number in `pubspec.yaml` for every build given to testers.
- Gradle can reuse an old Dart library. Delete
  `build/app/intermediates/merged_jni_libs/developmentRelease` first, and check
  that a new text is inside the APK.
- Install with `adb install -r`, which keeps the player's data.

## 6. Builds in testers' hands

| Build | Can share a room with today's build? |
|---|---|
| 30 December (1.1.7) | Yes. Use this one. |
| 29 December (1.1.5 and 1.1.6) | Yes, but they do not find an online game again as well after a lost connection. |
| 28 December, evening (1.1.2) | Yes, but most words show an emoji instead of a picture. |
| 28 December (1.1.1) | Yes, but it never asks for the minimum version. |
| 27 December (1.1.0) | It can join, but it still reports itself offline when its player switches apps. Better to update. |
| 23 and 24 December (1.0.3) | No. An online guest can stay behind when the host starts the next round. Update first. |

Builds from 1.1.2 on ask the server for the minimum version.

## 7. Where things stand

**Finished:** both game modes, friends and invites, private cup, weekly
challenges, statistics and badges, chat with questions, rules, filter, mute,
report and block, usage consent, frames and flame avatar, seasons, app icons,
light and dark themes, Arabic and English.

**Finished but never proven in real life:**
- An online game between four or more people on their own phones.
- Earning and spending season coins on a phone (first chance: 1 January 2027).
- Real purchases, production ads, iPhone.
- The launcher icon on phones other than a Samsung with Android 13.

**Live project:** every migration in the repository is applied, the last one
(`20270109000000_pre_launch_limits.sql`) on 30 December 2026. Older builds keep
working with it.

**Waiting for the owner:** Google Play account, ad unit IDs, a support contact,
the friends' test. The steps up to publishing are in the
[launch checklist](store/launch-checklist.md).

## 8. Next, in order

1. Friends' online test, and the fixes it brings. Include: everyone switches to
   another app together, a long wait before starting, and a host who leaves.
2. Google Play account and closed test, started at the same time: a new
   personal account needs 12 testers for 14 days in a row.
3. Watch the season start on 1 January.
4. Capacity and ten-player tests.
5. Easier first game, room links and sharing.
6. More words in the small categories, then host-owned word packs.
7. Permanent coin shop, once players hold spare coins.
8. Release pipeline, at about 95%.
