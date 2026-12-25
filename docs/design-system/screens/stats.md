# My stats

Route `/stats` (`AppRoutes.stats`), `StatsView` in
`lib/features/stats/presentation/views/stats_view.dart`, parts in
`views/widgets/`. Needs a `PlayerStatsCubit`. Content at most 600 px wide; the
whole page scrolls and pulls to refresh.

| Part | What it shows |
|---|---|
| Stage | Blue (`stageTalk`, both themes) with rounded bottom corners, also behind the status bar. `PageHeader`, avatar 92 with a gold ring, name (2 lines at most), "played 15 games and 32 rounds" |
| Numbers | Wins, impostor spotted (correct votes), escapes. Thin lines between. Under them one small line with the rounds as impostor |
| Badges | "Badges" and "2 of 6", then three columns of round medals. Unlocked: gold with a darker bottom edge and "Yours". Locked: dark, grey, dimmed, with "15 of 50" |
| Secure card | Only for a guest (`isGuest`), at the bottom. Opens the upgrade page |

- A badge is one button. It opens a small sheet with the medal, its name, what
  it is for and the progress. The spoken label has the name, the description
  and the state. Keys `badge-<id>` stay on the tile.
- `startAtBadges` scrolls to the Badges heading once.
- `StatsPlayer? player` (name, avatar id, user id) is given by the router.
  Without it the stage shows only the title and the games line. An unknown
  avatar id falls back to the default face of the user id, like the Me page.
- The icons come from `GameFeature`; there is no flag or magnifying glass, so
  the medals use door, clock, medal, cup, mask and target.
- Medals are rows of `Expanded` cells, never a fixed aspect ratio, so large
  text only makes a row taller.
