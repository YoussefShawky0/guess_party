# Components

- **`GameButton`**: chunky button with a darker bottom edge. `variant`
  primary, secondary or reward (gold, for the one celebratory action such as
  "View final leaderboard"; it takes the place of primary), `size` lg or md,
  optional `icon`, `isLoading`.
  `onPressed: null` is the disabled look. Fills the available width; the
  height is a minimum, so the label wraps and the button grows with the text
  scale. Calls `GameFeedback.tapHaptic()` on tap. Has a focus ring and a
  button semantics role.
- **`PageHeader`**: title row of a pushed page: round back button (40 px, tap
  area 44), centred title, optional `trailing`. `onBack` replaces the pop.
- **`TabTitle`**: the big title at the start of a tab page. It scrolls away.
- **`FeatureIcon`**: the drawn icons, one per feature. They replace emoji and
  icon fonts. Drawings are in `tool/art/icons.js`; `tool/art/export.py` makes
  the PNGs.
- **`softText`**: style of second lines and captions.
- **`HomeTabBar`**: four equal targets with drawn 28 px icons, the player's
  avatar on Me, and game-font labels. A pill and a stronger label mark the
  selected tab. Crew shows the count of incoming friend requests. Me shows a
  gold dot when the account can be secured and the player has played a game.
  Screen readers hear the tab name, position, selection and badge information.
- **`PlayerAvatar`**: initial in a circle, color picked from a fixed palette by
  a stable hash of the name. `showDot` adds the warning dot.
- **`AnimatedGameBackground`**: faint drifting glyphs behind a screen. One
  30 s `AmbientLoop` drives a `CustomPainter`; glyphs are laid out once.
- **`AmbientLoop`**: one repeating controller for a decorative backdrop. It gives the builder the animation for a painter's `repaint:`. One still frame with reduce motion. It stops when the ticker mode is off, when the app is not resumed, and after 60 s without a pointer inside it. Any pointer resumes it.
- **`Shimmer`**: groups `ShimmerBlock` placeholders under one live loading
  label. One light band sweeps across the group in reading order. Reduced motion
  keeps the blocks still and uses their plain surface colour.
- **`WaveBackdrop`**: a slow wavy gradient in the colours of one avatar (`WavePalette.from`). The waves keep the avatar's hue and the dark side leans to navy, so pink never turns red. White text keeps contrast 4.5:1 on every pixel, and the avatar stays brighter than the backdrop. 12 s loop made of whole cycles, so it has no jump. Built on `AmbientLoop`.
- **`CrewScene`**: the Home picture, 360 x 372 design units. The crew sits
  round a table with word cards and the red imposter holds a "?" card. The
  art scales up to 600 px wide and can shrink further with `maxHeight`, with
  a full-width backdrop. Pass the status bar height as `topInset` and put
  settings in `trailing` at the top end. The title (`homeTitle`) is on the
  table. One short act plays every 7 to 10 s, the first after 4 s, in the order
  stare, glance, duck. The stare always starts with the lamp: it trembles, goes
  out for a moment and comes back (1.8 s, a swing of at most 2 degrees), and the
  faces turn to the imposter while it is dark. The picture darkens once; only
  the bulb and cone carry the flicker (WCAG 2.3.1). Tapping a character makes
  it react. Reduce motion keeps the scene still and taps change the pose. It
  pauses when the app is in the background, when `TickerMode` is off and after
  60 s without a pointer. Screen readers get one label for the scene.
  The artwork in `assets/images/crew/` comes from `tool/art/export.py`.
- **`FlipCard`**: turns a card over in 3D (Y axis, 650 ms) from `front` to
  `back` when `isFlipped` becomes true; tapping the face-down card calls
  `onTap`. Only front → back animates; going back is instant so a secret on
  the back never shows again. Give each new owner of the secret a new `key`
  (the role reveal keys it by player id). Reduce motion swaps faces with no
  turn.
- **`showAvatarPicker`**: sections Free, Disguises, Animals; `canUse` (default free only) decides what is pickable, locked avatars stay visible with a lock badge and return `AvatarPickerLocked(id)` (the tapped avatar). `trialId` marks the one avatar that is usable only through a running trial: a small "24h" badge (clock icon + text, spoken label), no lock.
- **`StoreBundleCard`**, **`StoreProductRow`**, **`StoreProductAction`** and **`GameOverRemoveAdsLine`**: the purple Party pack card (gold price button), a flat store row (face or icon, name, one line, `SmallGameButton`), the price/Owned/Pending part on its own (shared with the locked-avatar sheet), and the small dismissible Game Over line. See `screens/store.md`.
- **`showLockedAvatarSheet`** / **`LockedAvatarSheet`**: opened by the caller after the picker closed. The avatar large, its pack, the 12 avatars, Buy with the store's own price (primary), then, for the profile only and only when `AvatarTrialService.canOffer`, "Watch one ad to use this avatar for 24 hours" (secondary, with a video icon, so it is plainly an ad), then "See the store" as a text button. Messages (failed purchase, no ad) sit inside the sheet with an icon, never a snack bar. Pops `LockedAvatarOutcome.usable` after a purchase or an earned trial, `openStore`, or null. No countdown, no pre-selection; a seat on the Shared-Device screen passes no trial service.

## Round widgets

In `lib/features/game/presentation/round/`:

- **`RoundLayout`**: stage on top, body that scrolls, action fixed at the bottom.
- **`RoundStage`**: the coloured top. It replaces the app bar and always has the
  leave button. With `waveColor` it shows a `WaveBackdrop` instead of the flat
  colour, also behind the status bar.
- **`RoundStatusLayout`**: loading, errors and empty rooms. Same stage, so the
  leave button is always in reach.
- **`RoundCountdown`**: the only clock on a round screen. It rounds up and calls
  `onTimeUp` after the frame, so callers must not wait for another frame. Show it
  with `RoundTimerRing` (talking) or `RoundTimerPill` (voting).
- **`SuspectGrid`**: faces to choose from. It never shows vote counts.
- **`RoundResultView`**: the result of a round, for both modes. It only appears
  after the server has revealed the word and the imposter.
- **`CharacterCard`**: the online word card. Tap to hide. Its height never changes,
  and the hidden face is built without knowing the role.
- **`GameConnectionFeedback`**: the reconnecting notice. It takes its own space
  under the screen and never covers a button.
