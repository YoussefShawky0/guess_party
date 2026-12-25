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

## One card on Home

Under its buttons Home shows at most one card (`HomeNowCard`, picked by the pure
`pickHomeNow`). The order is the order of weight:

1. A friend's invite. Someone is waiting for the player right now, and it
   runs out. It always wins.
2. The running cup that ends first, when it ends within 48 hours and the
   player already has games and a place in it.
3. The weekly challenge that is closest to done, from half way on and not yet
   earned. Ties keep the list order.
4. Nothing. A new player with no progress sees an empty spot, never filler.

Why one: a list of cards makes the player choose; one card says what matters
now. Why this order: the invite is the only one that can vanish while the
player looks, a cup deadline cannot be won back, a challenge lasts a week.
Every number on the card is the real one from when the data arrived and does
not tick. Failed loads hide the cup and the challenge; they never show old
numbers as if they were fresh.


### How the cards look and act

- All now cards share one frame: surface colour with no border, radius 20,
  icon or avatar on the start side, a heavy title, one light second line
  (`softText`), and, for a challenge, a 9 px gold bar on a dark track under
  the text only, never under the icon.
- The invite is one row: avatar, text and a small gold "Enter" pill (44 px tap
  area, spinner while joining, same width). There is no visible "Not now".
  The player swipes the card away in either direction, and a screen reader
  gets the same thing as a custom action named "Not now". While the invite is
  being joined it cannot be swiped. The card that was swiped away is hidden by
  `HomeNowCard` itself at once, even when the server call fails or is
  refused, so a dismissed card never stays in the tree.
