# Store privacy answers

What to enter in Google Play Console and App Store Connect, and what is still
missing before submitting. Based on the code at app version 1.1.7 and on the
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
| Contains ads | No for a build without ads. Yes once the production AdMob IDs are set |
| Target audience | 13 and older. Do not select any group under 13 |

Supabase, Sentry and Firebase Analytics act as service providers, so sending
data to them is "collected", not "shared". AdMob data is both.

| Data type | Collected | Shared | Optional | Purposes | Source |
| --- | --- | --- | --- | --- | --- |
| Approximate location (from IP) | Yes | Yes | No | Analytics, advertising, fraud prevention | AdMob, Analytics |
| Name (display name) | Yes | No | No | App functionality, account management, safety | Supabase |
| Email address | Yes | No | Yes | Account management | Supabase |
| User IDs | Yes | No | No | App functionality, account management, safety | Supabase |
| Purchase history | See note | No | Yes | App functionality | Google Play Billing |
| Other in-app messages (chat) | Yes | No | Yes | App functionality, fraud prevention and safety | Supabase |
| App interactions | Yes | Yes | No | App functionality, analytics, advertising, fraud prevention | Supabase, Analytics, AdMob |
| Other user-generated content (hints, cup names, reports) | Yes | No | Yes | App functionality, safety | Supabase |
| Crash logs | Yes | No | Yes | Analytics | Sentry |
| Diagnostics | Yes | Yes | No | Analytics, advertising, fraud prevention | Sentry, AdMob |
| Device or other IDs | Yes | Yes | No | Analytics, advertising, fraud prevention | AdMob, Analytics |

Usage analytics (Firebase) and crash reports (Sentry) are off until the player
agrees, and Settings, "Help improve the game", turns them off again. A type is
optional only when every source of it is optional, so only crash logs become
optional here. App interactions, diagnostics, device IDs and location also come
from AdMob, which has no switch other than Google's own ad consent form, so
those rows stay required.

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

| Data type | Linked to the user | Tracking | Optional | Purpose |
| --- | --- | --- | --- | --- |
| Name | Yes | No | No | App functionality |
| Email address | Yes | No | Yes | App functionality |
| Emails or text messages (chat) | Yes | No | No | App functionality |
| Gameplay content (includes earned rewards and equipped appearance) | Yes | No | No | App functionality |
| Other user content (hints, reports) | Yes | No | No | App functionality |
| User ID | Yes | No | No | App functionality |
| Device ID (analytics installation ID) | Yes | No | Yes | Analytics |
| Coarse location (from IP) | Yes | No | Yes | Analytics |
| Product interaction | Yes | No | Yes | Analytics |
| Crash data | Yes | No | Yes | App functionality |
| Performance data | Yes | No | Yes | App functionality |

Analytics and crash rows are marked as linked because they carry an
installation or device identifier. That is the cautious answer.

Device ID, coarse location, product interaction, crash data and performance
data are collected only after the player agrees (Settings, "Help improve the
game"). Apple still wants them declared. They are in
`ios/Runner/PrivacyInfo.xcprivacy`, which has to match this table:
`NSPrivacyTracking` is false and it names no tracking domains. The Runner
target's own code calls no required reason API, so that list is empty. The
plugins bring their own manifests.

Supabase stores earned items with award dates, the source week for streak rewards,
Flame expiry and equipped appearance for app functionality. Google Play covers
these records under App interactions. App Store Connect covers them under
Gameplay content. Reward and appearance records are deleted with the account.
Room player rows carry the appearance for that game. On a shared device only
the account owner's own seat carries one. The Frames page only reads and
changes these same records, so it adds no new data type.

Seasons records also fall under App interactions in Google Play and Gameplay
content in App Store Connect. Add this sentence to the privacy policy.

> We store your daily opening dates, coin balance, seasonal road progress, owned and equipped season items, and counted online game results to award coins and track your progress, we show your owned season items to accepted friends, and we delete these records when you delete your account.

Limit counters: since `20270109000000_pre_launch_limits.sql` (live since
December 30, 2026) the server keeps, per account, how many rooms were created and how often it came back
online in the current time window, and how often a hint or vote changed in a
round. They fall under App interactions (fraud prevention) and Gameplay content,
and are deleted with the account. Add this sentence to the privacy policy.

> We count how often your account creates rooms, reconnects, and changes hints or votes, to protect the game from abuse, and we delete these counts when you delete your account.

## Player reports and safety

Supabase stores the linked reporter and reported account IDs, the reported
display name, the room and optional message ID, the report category or legacy
reason, and review dates and status. A report about a chat message also saves
the message text for the owner to review. These records support player safety
and abuse review. The owner can record a suspension reason and expiry against
the account.

Reports are eligible for removal after 90 days. Each new report clears up to
200 older reports, and the owner can clear the backlog manually. If the
reported account is deleted, reports about it and its suspension are deleted. If the
reporting account is deleted, its ID is removed from the reports it filed and
the evidence stays until cleanup. See the [owner's report guide](player-reports.md).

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
| iOS still uses the AdMob test app ID, and the SDK is linked although unused | Apple | Declare or remove before submitting |

Already in place: message and player reports, muting, blocking, deleting the account in
the app, the policy link in Settings, and Google's ad consent form.

Closed by the consent work:

- Usage analytics and crash reports are off until the player agrees, with a
  switch in Settings (Apple 5.1.1(ii)). Tracing is off.
- Player rules: a rules page comes before the name page and before sign-in, and
  nothing else opens until it is accepted (Google user generated content). The
  full rules are always open from Settings. After signing out the page comes
  once more before the next sign-in. The same page asks, with a switch
  that starts off, whether usage and crash reports may be sent. Declining
  offers only the way back, plus signing out or deleting the account for a
  player who has one.
- The acceptance is kept on the phone for each account and version. It is
  sent to the server by `accept_terms`, and sent again later if it did not get
  there. A player the server already knows
  (`get_my_terms_version`) is not asked again.
- Chat, hints, player names and cup names go through a word filter on the
  server, in Arabic and English (Apple 1.2).
- The server parts of the rules, the word filter, rewards and player reports are
  live since December 27, 2026.
- Every ad request is marked for teens (`ageRestrictedTreatment` teen, content
  rating T), because the app does not know ages. The under-age-of-consent flag
  stays unset on purpose: nobody is claimed to be an adult or a minor.
- `PrivacyInfo.xcprivacy` is in the Runner target.

Still open:

- The iPhone project has not been built since the privacy file was added. On a
  Mac, build it and check that Xcode lists the file under Runner, Copy Bundle
  Resources, and that the archive's privacy report matches the Apple table.
- The full rules have no contact line for questions or appeals, because the app
  has no support contact yet. Add one when it does.
