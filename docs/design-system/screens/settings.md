# Settings

Route `/settings`, `SettingsView` in
`lib/features/home/presentation/views/settings_view.dart`, parts in
`views/widgets/settings/`. Content at most 600 px wide.

| Part | What it shows |
|---|---|
| Account card | The saved face (`avatarId` from the router, else the default face of the user id), name, "guest account" or the email, and a compact "Secure" button (spoken as "Secure account") while the account can be secured. No session: no card |
| Game | One card: sounds and vibration (switches), look and language with the current value at the end |
| More | How to play, Store (only when the store is visible), check for updates (when supported), ad privacy choices (when Google requires it), privacy |
| Delete account | Quiet red text under the cards. Asks first |
| Footer | App version and developer as two quiet centred lines. The developer line opens the GitHub page (`settings-developer`, 44 px high) |

- Rows are `SettingsRow` inside a `SettingsGroup`: thin lines, no card per
  row, no subtitles. Every row has its `FeatureIcon`: sound, vibration, moon,
  globe, gamepad, store, update, shield (ad privacy), lock (privacy).
- The session comes from the `session` parameter, else from get_it when an
  `AuthSessionService` is registered. The router passes the saved avatar
  (`_savedAvatarId()`). After the upgrade page closes the card is read again.
- Keys stay: `settings-sound`, `settings-sound-switch`, `settings-vibration`,
  `settings-vibration-switch`, `settings-theme`, `settings-language`,
  `settings-store`, `settings-ad-privacy`, `settings-delete-account`,
  `settings-secure`, `settings-developer`.
- The how-to-play dialog and the update dialogs are unchanged.
