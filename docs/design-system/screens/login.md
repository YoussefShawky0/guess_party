# Sign in

Route `/auth` (`AppRoutes.auth`), `AuthView` in
`lib/features/auth/presentation/views/auth_view.dart`, parts in
`views/widgets/` (`auth_stage.dart`, `username_field.dart`,
`auth_onboarding_content.dart`). Content is at most 600 px wide.

| Part | What it shows |
|---|---|
| Stage | Blue (`stageTalk`) with rounded bottom corners, also behind the status bar, the same in both themes. Title "Who's the impostor?" (38, heavy), "The crew's game. 4 to 10 players", and the crew standing on the bottom edge |
| Name | "What's your name?", the field with a gold border (darker gold in the light theme) and the caption "Your friends will see this name" |
| Footer | The main button "Let's play" and the text button "I have an account", fixed at the bottom |
| Session ended | A quiet red banner between the stage and the name, only after the session ended |

- The player limits in the subtitle come from `RoomSetupLimits`, not from the text.
- "I have an account" opens email sign-in (`/login`).
- With the keyboard open the page scrolls: the field and the button stay in view.
- Guest sign-in keeps its rules: the name is validated, a successful sign-in
  waits half a second, then goes home, errors show the snackbar.

# Email sign-in

Route `/login`, `LoginView`. A page header (back, then the title of the mode),
one card with the fields, the main button and quiet text buttons.

- Three modes on one page: sign in, create a verified-email account, legacy
  username account (with its help text). Switching clears the form.
- Email and password are typed left to right, the password is hidden, and the
  autofill hints stay. "Forgot password?" asks for an email in a dialog.
- Back pops, or goes to `/auth` when nothing is below (deep link).
- Privacy and terms are not on these pages; they live in Settings.
