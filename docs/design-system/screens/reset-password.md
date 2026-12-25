# Reset password

Route `/reset-password`, `ResetPasswordView`
(`lib/features/auth/presentation/views/reset_password_view.dart`). Opened from
the link in the reset email.

| Part | What it shows |
|---|---|
| Header | Page header "Choose a new password" |
| Figure | A small crew figure: calm for the form, surprised for an expired link |
| Card | New password and confirmation, hidden, left to right |
| Button | "Update password" at the bottom, with a spinner while it works |

- Without a valid recovery session the page shows the figure, "the link is no
  longer valid" and a button back to sign-in. No fields.
- A mismatch is refused before anything is sent. A saved password goes to
  sign-in.
- Back pops, or goes to sign-in when the page was opened by the link.
- Passwords are never logged or shown; both fields ask the keyboard for a new
  password (autofill).

# Secure your account

`AccountUpgradeView` keeps its approved look. Its steps are separate widgets in
`views/widgets/`: `account_upgrade_form_step.dart`,
`account_upgrade_password_step.dart`, `account_upgrade_done_step.dart`.
