# Store

Route `/store`, `StoreView` in
`lib/features/store/presentation/views/store_view.dart`, parts in
`views/widgets/`. Needs a `StoreCubit`. Content at most 600 px wide.

| Part | What it shows |
|---|---|
| Bundle card | The Party pack on purple (`stageVote`, both themes): five real avatars (the middle one bigger), name, ONE line ("No ads after a game + 24 avatars. Pay once"), a gold price button with the store's own price string, and the saving line |
| Rows | Remove ads and the two packs as flat rows with thin lines: face or icon, name, one short line ("12 avatars"; "No ad after a game" with the `noads` icon) and a compact price button (`SmallGameButton`, 92 px wide, the price scales down and never wraps) |
| Optional ads | One quiet line above Restore, while Remove ads is not owned: "Ads you choose to watch stay optional" |
| Restore | "Restore purchases" as a text button under the list, always in reach |

- The saving line shows only when `partyPassSavingPercent` can work it out
  from the real offers (one currency, 5% or more). A price is always the
  store's own text; never invented.
- Every state stays: loading, unavailable (also "nothing to sell"), the note
  above the list when owned items are known, pending (the explanation sits in
  the row), owned, buying, restoring, the test-store banner and reset.
- Messages for a finished checkout and for restore are snack bars, one per
  new `outcomeSeq` / `restoreSeq`.
- `StoreProductAction` (price, Owned, Pending, spinner) is shared with the
  locked-avatar sheet. `compact` uses `SmallGameButton` at the end of a row.
- There are no trial hints on this page. The trial lives in the avatar sheet.
- The "movies pack" idea of the drawing is not an offer and is not shown.
