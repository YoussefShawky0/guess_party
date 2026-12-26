# Me (profile)

Route `/profile` (`AppRoutes.profile`), `ProfileView` in
`lib/features/home/presentation/views/profile_view.dart`, parts in
`views/widgets/profile/`. One scrolling tab, with content at most 600 px wide.

| Part | What it shows |
|---|---|
| Stage | Blue gradient with rounded bottom corners, also behind the status bar, the same in both themes. Avatar 108 with a white ring and a gold "Change" badge (the whole avatar is the button), name (2 lines at most), pill with the friend code |
| Numbers | Three equal boxes: games, wins, badges unlocked of total. Hidden until the summary is known. "3/9" stays in this order in Arabic |
| Save your progress | Dark green card, only for an account that can still be secured. Opens the upgrade page, then the user is read again |
| Rows | My stats, Store (only when the store is visible), Settings. A drawn icon, the label and a chevron that mirrors in Arabic |
| Log out | Apart from the rows, in red that reads on both themes, with the door icon. A guest first gets the warning dialog with two choices |

- A quiet centred line under the three boxes says wins count from Online
  games only. It shows and hides with the boxes.
- The friend code is always left to right. A tap copies it and says so, like
  Crew. The pill appears when the code loads successfully.
- The tab bar shows a gold dot on Me for an account that can be secured once
  the player has played a game.
- Colour is never the only sign: every row has its icon and its words.

## Cubits

Me reads the shell's `HomeCubit`, `BadgeSummaryCubit` and `FriendsCubit`,
including when the app opens at `/profile`. A name or avatar change is shared
immediately. Returning from another page quietly refreshes the account,
badge summary and friends.

## Rules that stay

- Avatar flow (`AvatarChangeFlow`): the picker with owned avatars and the
  running 24 h trial, the locked avatar sheet, buying, the trial, and its
  guards (same account, avatar not changed meanwhile). Home's "trial over" line
  uses the same class.
- Play repairs an expired avatar when it is visible. Returning to Play from
  Me checks for any expiry that happened there.
- The visible tab announces a failed avatar save once.
- Signing out needs no navigation here: the app's auth coordinator takes the
  player to the sign-in screen. The page only clears the saved badge count.
- Friends or stats failing never breaks the page.
