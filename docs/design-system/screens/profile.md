# Me (profile)

Route `/profile` (`AppRoutes.profile`), `ProfileView` in
`lib/features/home/presentation/views/profile_view.dart`, parts in
`views/widgets/profile/`. It replaced the profile bottom sheet. One scrolling
page, content at most 600 wide.

| Part | What it shows |
|---|---|
| Stage | Blue gradient with rounded bottom corners, also behind the status bar, the same in both themes. Avatar 108 with a white ring and a gold "Change" badge (the whole avatar is the button), name (2 lines at most), pill with the friend code |
| Numbers | Three equal boxes: games, wins, badges unlocked of total. Hidden until the summary is known. "3/9" stays in this order in Arabic |
| Save your progress | Dark green card, only for an account that can still be secured. Opens the upgrade page, then the user is read again |
| Rows | My stats, Store (only when the store is visible), Settings. A drawn icon, the label and a chevron that mirrors in Arabic |
| Log out | Apart from the rows, in red that reads on both themes, with the door icon. A guest first gets the warning dialog with two choices |

- The friend code is always left to right. A tap copies it and says so, like
  the Friends page. No pill while the code is missing or failed to load.
- A back button shows only when the page can pop, so the page can become a tab
  later.
- Colour is never the only sign: every row has its icon and its words.

## Cubits

`ProfileScope` gives the page its cubits. Opened from Home they are Home's own
(`HomeCubit`, `BadgeSummaryCubit`, `FriendsCubit`, passed as the route `extra`):
a new avatar or name shows on Home at once, no loading screen appears, and an
avatar save is one save that Home's reset of an expired avatar can see. A deep
link or a restart on `/profile` has no `extra`; the page then makes and closes
its own cubits. A parent that holds the cubits (the later tab bar) uses
`ProfileView` without the scope.

## Rules that stay

- Avatar flow (`AvatarChangeFlow`): the picker with owned avatars and the
  running 24 h trial, the locked avatar sheet, buying, the trial, and its
  guards (same account, avatar not changed meanwhile). Home's "trial over" line
  uses the same class.
- Home resets an expired avatar only while it is the current route, so it
  notices an expiry when the page is closed and Home is uncovered.
- A failed avatar save is said once, by the screen the player is on.
- Signing out needs no navigation here: the app's auth coordinator takes the
  player to the sign-in screen. The page only clears the saved badge count.
- Friends or stats failing never breaks the page.
