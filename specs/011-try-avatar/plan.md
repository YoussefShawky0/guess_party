# 011 Try an avatar

A locked avatar becomes a small sales page, and one ad lets a player try it for
24 hours. Cosmetic only. Debated with Astra; (A) marks what came out of it.

## Order

1. Locked-avatar sheet: preview, pack, price, buy. Useful with no ads at all. (A)
2. The trial, inside that sheet.

## Locked-avatar sheet

- The picker returns which avatar was tapped (`AvatarPickerLocked(id)`); today
  the id is lost. (A)
- Shows the avatar large, the 12 of its pack, Play's own price and a Buy button
  using the existing checkout. "See the store" stays as a second action.
- After a purchase the tapped avatar is offered at once.
- Shared-Device seats get the same sheet without the trial.

## Trial

1. Text: "Watch one ad to use this avatar for 24 hours". Always optional, with
   a clear way to close. (A)
2. Once per avatar per account, one active at a time. (A) Without this, one ad
   a day keeps a favourite for free and nobody buys the pack.
3. Offered only when: signed-in profile (never Shared-Device seats), the pack
   is not owned, pending or in checkout, no trial is active, this avatar was
   not tried before, a rewarded unit is configured. Checked before offering and
   again right before showing. (A)
4. The ad loads when the sheet opens; 10 s timeout; a late ad is disposed.
5. Granted only by the earned-reward callback, never by closing the ad. Each
   attempt is bound to the account and avatar it started with. (A) Saved at
   once by an app-lifetime service, not a widget.
6. After the ad the avatar is applied to the profile only if the same account
   is signed in and the profile avatar did not change meanwhile. (A) Otherwise
   it is simply unlocked in the picker.
7. Expiry: server time + 24 h; device time when the server does not answer.
   Compared with the device clock afterwards. Moving the clock back stretches a
   trial; accepted.

## Storage

On the phone (SharedPreferences), keyed by account id. Lead's decision against
(A), which asked for a Supabase table: this is a cosmetic worth one ad, and a
table needs a migration, RLS and a retry queue. Accepted: reinstalling allows a
second try, and opening the same account on another phone puts the free avatar
back. The second already holds for purchases on another Play account.

## Reset to the free avatar

`_repairPaidAvatar` runs once per Home today. It becomes: (A)
- waits until ownership is confirmed AND trials are loaded;
- runs on entering Home, on returning to the app, and at expiry while Home is
  visible; never in a room or a game, and open rooms keep the avatar;
- owned always wins, and a newer choice is never overwritten;
- after an expired trial, one quiet line with a way to the pack.

## Ads

- One shared SDK start and one "full-screen ad is open" flag for both formats. (A)
- A rewarded ad changes neither the after-game ad's counter nor `hasShownAd`.
- `ADMOB_REWARDED_ID`: Google's test unit in development and staging, optional
  in production; missing = no trial. It works without the interstitial id and
  must not put "Remove ads" on sale by itself. (A)
- "Remove ads" says it removes the ad after a game; optional ads stay. (A)

## Analytics

Sheet opened, checkout from the sheet, trial started, earned, failed, expired,
and pack bought after a trial. (A)

## Before release

Consent for players under the local consent age: UMP is called with empty
parameters today. To settle with the target-age answers. (A)
