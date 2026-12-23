# 010 Store

Income without touching the game: nothing sold helps anyone win. Debated with
Astra; (A) marks what came out of it.

## Products

One-time, non-consumable, never consumed. Prices are set in Play Console only.

| Product id | Gives |
|---|---|
| `remove_ads` | no ad after a game |
| `avatar_pack_01` | 12 disguise avatars, a25..a36 |
| `avatar_pack_02` | 12 animal avatars, a37..a48 |
| `party_pass` | all three |

The 24 existing avatars stay free. No subscription, currency, random reward or
countdown offer.

## Ownership

1. Google Play is the source of truth. Ownership follows the Play account of
   the phone, not the Guess Party account: every game account on that phone
   has it. No server check and no new tables. A modified app can unlock
   cosmetics; accepted at this size.
2. (A) Every start, resume (at most once a minute), and "Restore purchases"
   ask Play for the full list (`queryPastPurchases`). Only an answer without
   an error may remove ownership (refund). An error keeps the cache and sets
   `OwnershipStatus.cached`.
3. (A) Order for a purchase: grant and save to the cache, then
   `completePurchase`. A failed acknowledgement is retried at the next check.
   Pending purchases grant nothing and are never acknowledged.
4. (A) The `purchaseStream` listener is attached before anything else is
   asked, once, for the life of the app. Handling is serialized and
   idempotent by purchase token.
5. Nothing here is awaited at start and every store call has a timeout: the
   app must open normally with no store at all.
6. (A) The Party Pass is offered only while nothing in it is owned or
   pending. Play gives no credit for items already bought.
7. While the build shows no ads (no ad unit), `remove_ads` and `party_pass`
   are not offered.

## Stores

- Production flavor on Android: Google Play.
- Development and staging: `TestStoreService`. No money moves, prices read
  "Test", and the screen says so.
- (A) The test store needs both `config.environment != production` and
  `appFlavor != 'production'`. A mismatch gets the disabled store.
- Other platforms: `DisabledStoreService`; no entry points are shown.
- The two caches use different keys.

## Ads

One ad per finished game stays (owner's decision), only when leaving Game
Over. Gate, checked again right before `show()`:

| Ownership | Ad |
|---|---|
| owned (confirmed or cached) | no; drop a loaded ad at once |
| first check still running | skip this one |
| `remove_ads` or `party_pass` pending or in checkout | skip this one |
| confirmed not owned | yes |
| Play did not answer and nothing cached | yes |

Leaving Game Over never waits for the store.

Consent moves to `AdConsentService`, shared by all formats. Settings shows
"Ad privacy choices" when Google says it is required.

## Avatars

- Everyone can see every avatar; only owners can pick a paid one.
- Defaults always come from the free 24.
- Shared-Device: packs bought on the phone work for every seat.
- Refund: once ownership is **confirmed** without the pack, Home changes the
  saved avatar to the free default. Rooms already open keep theirs, and a
  rematch may carry it once more. Harmless, so no server change.

## Screens

- Store: from the profile sheet, Settings, and locked avatars in the picker.
- Game Over: one small "Remove ads" line, only after an ad really appeared in
  this session, when it is on offer. Can be dismissed for the session.
- States: loading, unavailable with retry, owned, pending, buying, test store.

## Later

Rewarded ad for a 24-hour avatar (next PR). A supporter frame needs new data
on the server, so it is not planned now.

## Before real money

Owner: Play developer account and payments profile, the four products with
these ids, AdMob ids, target age (decided: 13 and older) and Data safety answers, a privacy policy
that mentions ads and purchases. Then a license-tester purchase, refund and
restore on the production package. Until then real billing is untested.
