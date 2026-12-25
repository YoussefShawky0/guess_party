# Settings

Route `/settings`, `SettingsView` in
`lib/features/home/presentation/views/settings_view.dart`, parts in
`views/widgets/settings/`. Content at most 600 px wide.

| Part | What it shows |
|---|---|
| Account card | Face (the name's first letter, the session has no saved avatar), name, "guest account" or the email, and a compact "Secure account" button while the account can be secured. No session: no card |
| Game | One card: sound and vibration (switches), theme and language with the current value at the end |
| More | How to play, Store (only when the store is visible), app version and developer (values at the end), check for updates (when supported), ad privacy choices (when Google requires it), privacy policy |
| Delete account | Quiet red text at the bottom. Asks first |

- Rows are `SettingsRow` inside a `SettingsGroup`: thin lines, no card per
  row, no subtitles. The icon is a `FeatureIcon` only where one fits (Store,
  privacy); the other rows keep the space so titles line up.
- The session comes from the `session` parameter, else from get_it when an
  `AuthSessionService` is registered. After the upgrade page closes the card
  is read again.
- Keys stay: `settings-sound`, `settings-sound-switch`, `settings-vibration`,
  `settings-vibration-switch`, `settings-theme`, `settings-language`,
  `settings-store`, `settings-ad-privacy`, `settings-delete-account`,
  `settings-secure`.
- The how-to-play dialog and the update dialogs are unchanged.
