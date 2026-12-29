# Launch checklist (Google Play)

What is left between today's build and a public release. Android first.

## Owner

- [ ] Google Play developer account. A new personal account needs a closed test
      with 12 testers for 14 days in a row. Gather 16 to 20.
- [ ] Confirm the support email in `store_metadata/`. It becomes public.
- [ ] AdMob: the app ID and the ad unit IDs.
- [ ] Repository secrets: `PRODUCTION_DART_DEFINES_JSON`, `ADMOB_APP_ID`,
      `ANDROID_RELEASE_KEYSTORE_B64`, `ANDROID_RELEASE_KEYSTORE_PASSWORD`,
      `ANDROID_RELEASE_KEY_ALIAS`, `ANDROID_RELEASE_KEY_PASSWORD`.
      `release.yml` stops without them, and checks that the defines hold
      `APP_DISTRIBUTION=play` and the crash reporting address.
- [ ] A safe copy of the signing key, away from this computer.
- [ ] An online game of at least four people on their own phones.

## Play Console forms

- [ ] Data safety and the advertising ID, from [privacy-answers.md](privacy-answers.md).
- [ ] Content rating. The game has chat between players, and ads.
- [ ] Target audience: 13 and older.
- [ ] Listing texts from `store_metadata/android`.

## To make

- [ ] Phone screenshots in Arabic and English, a 1024 x 500 feature graphic and
      a 512 x 512 icon.
- [ ] A contact line in the full rules, once the support email is confirmed.
- [ ] Apply `20270109000000_pre_launch_limits.sql` to the live project.

## First production build

- [ ] Build it through `release.yml` and install it from the closed test track.
- [ ] Try a sign-in link, an ad, the store page and account deletion in it.
- [ ] Raise the minimum version only when players can already get the new build.
