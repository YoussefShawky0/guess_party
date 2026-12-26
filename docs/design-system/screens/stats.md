# My stats

Route `/stats` (`AppRoutes.stats`), `StatsView` in
`lib/features/stats/presentation/views/stats_view.dart`, parts in
`views/widgets/`. Needs a `PlayerStatsCubit`. Content at most 600 px wide; the
whole page scrolls and pulls to refresh.

| Part | What it shows |
|---|---|
| Stage | Blue (`stageTalk`, both themes) with rounded bottom corners, also behind the status bar. `PageHeader`, avatar 92 with a gold ring, name (2 lines at most), "played 15 games and 32 rounds" |
| Numbers | Wins, impostor spotted (correct votes), escapes. Thin lines between. The rounds as impostor are not shown on this page |
| Badges | "Badges" and "2 of 6", then three columns of round medals. Unlocked: gold with a darker bottom edge and "Yours". Locked: dark, grey, dimmed, with "15 of 50" |
| Secure card | Only for a guest (`isGuest`), at the bottom: "Secure your account" and "So you never lose these numbers". Opens the upgrade page |

- A quiet centred line under the numbers says wins, escapes and spotted
  imposters count from Online games only. The same line (`isOnlineOnly`) sits
  under the description in the sheet of champion, master of disguise and
  detective.
- A badge once earned stays unlocked (the server's `badges` list, which may be
  missing: then the numbers decide). Its medal, "Yours", spoken state and
  sheet look exactly like any unlocked badge, even if the number is lower now.
- A badge is one button. It opens a small sheet with the medal, its name, what
  it is for and the progress. The spoken label has the name, the description
  and the state. Keys `badge-<id>` stay on the tile.
- `startAtBadges` scrolls to the Badges heading once.
- `StatsPlayer? player` (name, avatar id, user id) is given by the router
  (`_statsPlayer()`). Without it the stage shows only the title and the games
  line. An unknown avatar id falls back to the default face of the user id,
  like the Me page.
- Medal icons (`GameFeature`, about 36 px in the 74 px coin): flag, gamepad,
  medal, cup, mask, search.
- Medals are rows of `Expanded` cells, never a fixed aspect ratio, so large
  text only makes a row taller.
