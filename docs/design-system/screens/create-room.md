# Create room

Three pages share the room-setup look: Create room (two steps), "Who is
playing?" and the countdown.

| Page | Content | Action |
|---|---|---|
| Step 1 | Online / Shared-Device switch, category tiles, rounds, hint time, and (Online only) max players under "More settings" | "Create room", or "Next" for a Shared-Device table |
| Step 2 (Shared-Device) | Saved group offer, one row per player (avatar, name, remove), dashed "Add player" | "Start game" |
| Countdown | 3, 2, 1, GO! on a plain background | None. A failed lookup offers Retry and Go back |

- Title row is `PageHeader` on the page's own background, under the status bar.
  In step 2 the arrow goes back to step 1 (`Key('roster-back')` is on the
  header); while the room is being created it does nothing. On step 1 it
  leaves the form, or goes Home when there is nothing to pop ("Play again").
- Content up to 600 px wide, 18 px side padding, same as Join room. The bottom
  bar is pinned above the keyboard and says why the button is off in a line
  above it.
- Section titles use `titleLarge`, row texts `labelLarge`, helper lines
  `softText`. Selected tiles have a gold border and a check mark, so colour is
  not the only sign. Category emoji are server data and stay.
- The saved-group card shows only while every row is blank. A rematch never
  offers it.
- The form keeps its state while loading categories or the saved setup; the
  button says what it is waiting for.
