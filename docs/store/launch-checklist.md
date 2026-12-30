# Launch checklist (Google Play)

What is left between today's build and a public release. Android first.

## Owner

- [ ] Google Play developer account. A new personal account needs a closed test
      with 12 testers for 14 days in a row. Gather 16 to 20.
- [x] Confirm the support email in `store_metadata/`. It becomes public.
- [ ] AdMob: the app ID and the ad unit IDs. They need a free AdMob account, not
      a Play account. The first build can go up without ads.
- [ ] Only for building on GitHub, not for `make-play-aab.cmd`. Repository secrets: `PRODUCTION_DART_DEFINES_JSON`, `ADMOB_APP_ID`,
      `ANDROID_RELEASE_KEYSTORE_B64`, `ANDROID_RELEASE_KEYSTORE_PASSWORD`,
      `ANDROID_RELEASE_KEY_ALIAS`, `ANDROID_RELEASE_KEY_PASSWORD`.
      `release.yml` stops without them, and checks that the defines hold
      `APP_DISTRIBUTION=play` and the crash reporting address.
- [x] A safe copy of the signing key, away from this computer. Its passwords
      still need their own safe place.
- [ ] An online game of at least four people on their own phones.

## Play Console forms

- [ ] Data safety and the advertising ID, from [privacy-answers.md](privacy-answers.md).
- [ ] Content rating. The game has chat between players, and ads.
- [ ] Target audience: 13 and older.
- [ ] Listing texts from `store_metadata/android`.

## To make

- [x] Phone screenshots in Arabic and English, a 1024 x 500 feature graphic and
      a 512 x 512 icon. Drawn by [tool/campaign](../../tool/campaign/README.md).
- [x] A contact line in the full rules, once the support email is confirmed.
- [x] Apply `20270109000000_pre_launch_limits.sql` to the live project.

## First production build

- [ ] Double-click `make-play-aab.cmd` on the owner's computer (or run
      `release.yml`) and install the build from the closed test track. The signed
      file lands in `release-kit/aab`. Without IDs in `config/play.local.json`
      it has no ads and no crash reports.
- [ ] Try a sign-in link, an ad, the store page and account deletion in it.
- [ ] Raise the minimum version only when players can already get the new build.
