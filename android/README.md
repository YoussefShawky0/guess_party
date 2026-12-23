# Android rewarded ads

Set the optional `ADMOB_REWARDED_ID` Dart define to the production Android
rewarded ad unit ID (`ca-app-pub-<publisher>/<unit>`). If the define is absent,
production builds omit avatar trials. Development and staging builds use
Google's public Android rewarded test unit automatically.

Production still uses the `admobAppId` configured in Android's
`key.properties` for the AdMob app ID.

`ADMOB_INTERSTITIAL_ID` independently controls after-game ads and eligibility
to sell Remove Ads or Party Pass.
