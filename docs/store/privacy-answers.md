# Store privacy answers

What to enter in Google Play Console and App Store Connect, and what is still
missing before submitting. Based on the code at app version 1.0.3 and on the
store rules read on December 27, 2026. Update this file and the
[privacy policy](https://youssefshawky0.github.io/guess-party-privacy/)
together whenever an SDK, a table with user data, or an ad setting changes.

These answers assume a production build with Firebase, Sentry and AdMob turned
on. Both stores ask for the total across every version being distributed.

## Links for both stores

| Field | Value |
| --- | --- |
| Privacy policy | `https://youssefshawky0.github.io/guess-party-privacy/` |
| Arabic policy | `https://youssefshawky0.github.io/guess-party-privacy/ar.html` |
| Account deletion | `https://youssefshawky0.github.io/guess-party-privacy/#data-deletion` |

## Google Play: Data safety

| Question | Answer |
| --- | --- |
| Collects or shares required user data types | Yes |
| All data encrypted in transit | Yes |
| Account creation | Username and password (email); guest play is also offered |
| Users can request deletion | Yes, with the account deletion link above |
| Contains ads | Yes, once the production AdMob IDs are set |
| Target audience | 13 and older. Do not select any group under 13 |

Supabase, Sentry and Firebase Analytics act as service providers, so sending
data to them is "collected", not "shared". AdMob data is both.

| Data type | Collected | Shared | Optional | Purposes | Source |
| --- | --- | --- | --- | --- | --- |
| Approximate location (from IP) | Yes | Yes | No | Analytics, advertising, fraud prevention | AdMob, Analytics |
| Name (display name) | Yes | No | No | App functionality, account management | Supabase |
| Email address | Yes | No | Yes | Account management | Supabase |
| User IDs | Yes | No | No | App functionality, account management | Supabase |
| Purchase history | See note | No | Yes | App functionality | Google Play Billing |
| Other in-app messages (chat) | Yes | No | Yes | App functionality, fraud prevention and safety | Supabase |
| App interactions | Yes | Yes | No | App functionality, analytics, advertising, fraud prevention | Supabase, Analytics, AdMob |
| Other user-generated content (hints, cup names, reports) | Yes | No | Yes | App functionality | Supabase |
| Crash logs | Yes | No | No | Analytics | Sentry |
| Diagnostics | Yes | Yes | No | Analytics, advertising, fraud prevention | Sentry, AdMob |
| Device or other IDs | Yes | Yes | No | Analytics, advertising, fraud prevention | AdMob, Analytics |

Purchase history: today the owned products stay on the phone and Google Play
handles the payment, so the app does not collect it. Change this to "Yes" when
ownership moves to the server.

AdMob rows follow Google's own
[data disclosure](https://developers.google.com/admob/android/privacy/play-data-disclosure).

Also answer the **Advertising ID** declaration: yes, for advertising. The
AdMob SDK adds the `AD_ID` permission to the built app.

## Apple: App Privacy

The iPhone build has no ads and no store (`registerStoreAndAds` and
`selectStore`), so nothing is used for tracking.

| Data type | Linked to the user | Tracking | Purpose |
| --- | --- | --- | --- |
| Name | Yes | No | App functionality |
| Email address | Yes | No | App functionality |
| Emails or text messages (chat) | Yes | No | App functionality |
| Gameplay content (includes earned rewards and equipped appearance) | Yes | No | App functionality |
| Other user content (hints, reports) | Yes | No | App functionality |
| User ID | Yes | No | App functionality |
| Device ID (analytics installation ID) | Yes | No | Analytics |
| Coarse location (from IP) | Yes | No | Analytics |
| Product interaction | Yes | No | Analytics |
| Crash data | Yes | No | App functionality |
| Performance data | Yes | No | App functionality |

Analytics and crash rows are marked as linked because they carry an
installation or device identifier. That is the cautious answer.

Supabase stores earned items with award dates, the source week for streak rewards,
Flame expiry and equipped appearance for app functionality. Google Play covers
these records under App interactions. App Store Connect covers them under
Gameplay content. Reward and appearance records are deleted with the account.
Room player rows carry the appearance for that game.

## What the policy covers

| Rule | Where |
| --- | --- |
| Google: app and developer named, privacy contact | Short version, Contact us |
| Google: data types, uses, who receives them | Information we collect, How we use it, Sharing |
| Google: secure handling, retention, deletion | Storage and security, How long we keep it, Delete your account |
| Google: deletion link works without the app | `#data-deletion`, by email |
| Apple 5.1.1(i): what, how, and all uses | Information we collect, How we use it |
| Apple 5.1.1(i): equal protection by third parties | Service providers and sharing |
| Apple 5.1.1(i): retention, withdrawing consent, deletion | How long we keep it, Your rights, Delete your account |
| Apple 5.1.1(v): delete the account in the app | Settings, Delete Account |

## Missing in the app

A policy page cannot fix these. They need app work before submitting.

| Gap | Store | Rule |
| --- | --- | --- |
| No terms or player rules, and nothing asks players to accept them before chat | Google | [User generated content](https://support.google.com/googleplay/android-developer/answer/9876937) |
| Chat text is not filtered for objectionable words (only usernames are) | Apple | [Guideline 1.2](https://developer.apple.com/app-store/review/guidelines/#user-generated-content) |
| No switch or consent for usage analytics | Apple | [Guideline 5.1.1(ii)](https://developer.apple.com/app-store/review/guidelines/#data-collection-and-storage) |
| Ads do not treat players aged 13 to 17 differently | Google | Consent and ads rules for teens in some countries |
| No `PrivacyInfo.xcprivacy` in the iOS project | Apple | Required reason APIs |
| iOS still uses the AdMob test app ID, and the SDK is linked although unused | Apple | Declare or remove before submitting |

Already in place: message reports, muting, blocking, deleting the account in
the app, the policy link in Settings, and Google's ad consent form.
