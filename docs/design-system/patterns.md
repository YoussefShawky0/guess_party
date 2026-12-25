# Patterns

## A screen has one job

1. The top says where the player is.
2. The middle shows people or things, with faces before text.
3. One main button at the bottom says exactly what will happen.

Anything risky or rare is a small text button that asks first.

## Navigation

- Play (`/home`), Arena (`/arena`), Crew (`/friends`) and Me (`/profile`)
  share an indexed tab shell. Each path can open directly. System back from
  Arena, Crew or Me returns to Play. Tapping the current tab scrolls it to
  the top.
- Push feature pages such as settings and cup details over the shell. Going to
  a room or game replaces the shell. Game exits go to `/home`.
- `ShellTab` reports visibility when the tab is selected, the app is in the
  foreground and the root navigator has no covering page. Dialogs leave the
  tab visible.
- The shell owns the account cubits. It loads once when opened, then refreshes
  the visible tab at most once every 15 seconds. Returning from a covering
  page refreshes immediately. App resume checks the same window and refreshes
  invites.

## Hidden information

- Before the result, a screen never shows a vote or a count per player. Showing
  how many people have voted is fine.
- A hidden card looks and reads the same for the imposter and the others.
- A widget is shared by the online and shared-phone modes only when it cannot
  leak anything in either.

## Do

- One primary `GameButton` per screen. Everything else is secondary or a text
  button.
- Use `EdgeInsetsDirectional`, `AlignmentDirectional`, and `DirectionalFaIcon`
  for arrows, so Arabic (RTL) mirrors correctly.
- Test new components at text scale 2.0 in `ar` and `en`, with the real font
  (see `test/helpers/game_ui_helpers.dart`, `loadGameFonts`).
- Put `AnimatedGameBackground` outside any `BlocBuilder`/`BlocConsumer` so
  state changes never rebuild it.

## Don't

- Do not show `AnimatedGameBackground` during gameplay rounds (hints, voting,
  results, role reveal, pass device). It is for Home, Create/Join room,
  Waiting Room, Stats and Game Over. Rounds use `GameButton` only.
- Do not use `GameButton` for per-row actions in lists (the vote buttons) or
  in a dialog's `actions` bar; it fills the width. Keep those as Material
  buttons. A dialog that needs one big choice puts it in its content column
  (see the guest logout dialog on the Me page).
- Do not change logic in a visual swap. Every `onPressed` condition, loading
  state and navigation call must stay exactly as it was; the existing tests
  for the screen must pass unchanged.
- Do not add a second primary button, or a danger-styled button for a
  confirmation (use a plain `TextButton`).
- Do not hard-code user-visible strings; use l10n (`en` and `ar`).
