# 012 Game rounds

New screens for the hints, voting and result phases, in both modes. The owner
approved the pictures. No database change, no new package, no change to scoring
or phase rules.

## Shared base (already in place, do not edit)

`lib/features/game/presentation/round/`

- `round_rules.dart`: `speakingOrder`, `currentVoter`, `roundGains` (pure).
- `round_stage.dart`: `RoundLayout(stage, body, action)`, `RoundStage(color,
  title, onLeave, trailing, child)`. The stage replaces the app bar.
- `round_countdown.dart`: `RoundCountdown` (the only clock), `RoundTimerRing`,
  `RoundTimerPill`, `formatRoundTime`.
- `suspect_grid.dart`: `SuspectGrid(candidates, selectedId, onSelect)`.

Strings: every `round*` key plus `cannotVoteForSelf`, `youAreImposter`,
`voteSubmittedWaiting`, `syncingRole` exist in both languages. Do not edit the
ARB files or run gen-l10n. Colours: `AppColors.stage*`.

## Screens

**A1. Shared hints** (blue `stageTalk`). Title `roundOf`. Ring timer 190 px (160
when more than 5 players), `roundTalkTitle`, `roundTalkHelp`. Body: heading
`roundSpeakingOrder`, then faces in `speakingOrder`, at most 5 per row. The
first one has a gold ring and `roundStarts`; the others are slightly dimmed.
Action: one primary button `roundFinishTalking`. No confirmation dialog: the
label says what happens.

**A2. Shared voting** (purple `stageVote`). Title `votingPhase`, trailing
`RoundTimerPill`. The voter's face, `roundYourTurn(name)`, `roundVotePrivate`,
`roundVotedCount`. With more than 5 players, face and text sit side by side. Body:
`roundWhoSuspect` and the `SuspectGrid` without the voter. Action: primary
`roundConfirmVote(name)`, disabled with `roundPickSuspect` until a face is
chosen; under it a small text button `roundSkipVoting` with the existing
skip confirmation dialog. When everyone voted: `roundAllVoted`,
`roundAllVotedHelp` and the primary button `roundShowResult`.

**B1. Online round.** The top is fixed: blue stage, `roundOf`, then one row with
the word card and the time. Green `stageInnocent` card with the word, or red
`stageImposter` card with `youAreImposter` (use `roundYourWord` /
`roundYourRole` as its small first line). Tapping hides it. Below, the chat
fills all remaining space with its input at the bottom, hint text
`roundWriteHint`. Host only: text button `roundVoteNow` under the input, keeping
the existing confirmation dialog.

**B2. Online voting** (purple). The word card stays available. Same `SuspectGrid`
and confirm button; after voting, a calm "vote sent, waiting" state with the
progress count. Host only: `roundSkipVoting`, with the existing confirmation.

**B3. Round result, one widget for both modes** (`RoundResultView`). Red
`stageImposter` when the imposter escaped, green `stageInnocent` when caught.
Title `roundResultTitle`. Imposter's face 112 px, `roundImposterEscaped` /
`roundImposterCaught`, name and `roundImposterVotes`, pill `roundWordWas`. Body:
`roundRanking` with `roundAfterRounds`; one row per player: rank, face, name,
`+n` from `roundGains` (nothing when 0), total. Equal totals share a rank.
Action: `roundNext`; on the last round the gold `viewFinalLeaderboard`; online
non-host players see the existing waiting messages. Every online player also
needs to see who voted for whom only as far as today's screen shows it (counts),
nothing more.

## Rules that must hold, each with a test

1. **Never skip voting by accident.** `GameCubit.progressPhase` finalizes voting
   when the phase is already voting, so a double tap, or a tap racing the timer,
   could end voting with no votes. Button and timer share one per-round
   in-flight guard, and both check that the phase is still `hints` right before
   the call.
2. **One `RoundCountdown` per screen.**
3. **Shared turn comes from `currentVoter`.** Never store an index. Clear the
   selection when the voter changes. After confirm, lock until the state holds
   the vote; unlock when the vote fails. Make `sendVote` return `Future<bool>`.
4. **Shared mode must show failures.** Its listener ignores
   `GameLoaded.nonFatalError`; show it with `showGameWarningSnackBar` once per
   `nonFatalMessageId`.
5. **No vote counts and no votes on screen before the result.**
6. **Hidden word card is identical for both roles**: size, colour
   (`stageHidden`), text (`roundCardHidden`, `roundTapToShow`), and semantics
   label. It shows again on a new round. Role not known yet: keep the syncing
   state, never guess.
7. **The chat keeps its state.** Opening the keyboard, hiding the card or a
   game-state update must not recreate `ChatCubit` or lose the typed text. On a
   small screen with the keyboard open nothing overflows.
8. **Results need** `imposterPlayerId` and `character`; until then show progress.
9. Leaving, `PopScope`, analytics, sounds, reconnect notices, error screens,
   auto-finalize and all navigation stay exactly as they are.
10. **Layout**: 4 and 10 players, 320x640 at text scale 1.3 and 360x800 at 1.0,
    Arabic and English, light and dark, no overflow. Never use
    `GameConstants.maxPlayers`.

## Split

- **Lane A** owns `local_mode_game_screen.dart`, new files
  `round/shared_hints_view.dart` and `round/shared_voting_view.dart`,
  `game_cubit.dart` (only `sendVote`'s return value). It deletes
  `shared_device_skip_phase_button.dart` and
  `shared_device_vote_target_dialog.dart`, and in `shared_device_phase_content.dart`
  everything except `SharedDeviceResultsContent`, which the result phase keeps
  until the join.
- **Lane B** owns `game_view.dart`, `online_game_content.dart`,
  `voting_phase_content.dart`, `voting/*`, `character_card.dart`,
  `chat_widget.dart`, new files `round/online_*.dart` and
  `round/round_result_view.dart`. It deletes what it replaces, except files
  `shared_device_phase_content.dart` still imports.
- **Join** (lead): put `RoundResultView` in the shared screen, delete
  leftovers, update `docs/design-system/`.

## After the design debate

- `RoundCountdown` rounds up and reports time-up after the frame, so a phase
  never ends early or during a build.
- **Lane C** fixes `GameCubit`: online guests follow `rooms.current_round` to
  the next round, `playerScores` follow the players stream, and an accepted vote
  is confirmed even when its live update is lost.
- Kept: `+10` in the result shows who guessed right. The round is over, and the
  totals already show it.
