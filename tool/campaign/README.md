# Campaign pictures

Store pictures, LinkedIn and social posts, in Arabic and English. All of them
are one brick wall with the crew from `tool/art/crew.js` on it.

```
STORE_SHOTS=ar flutter test test/tools/store_shots_test.dart
STORE_SHOTS=en flutter test test/tools/store_shots_test.dart
python tool/campaign/export.py "C:/Program Files/Google/Chrome/Application/chrome.exe"
```

The first two draw the real app screens into `build/store-shots`. The last one
puts everything into `release-kit`, which git ignores.

- `campaign.js`: the wall, the red cord, the store pictures, the feature graphic.
- `social.js`: LinkedIn, posts and stories, and every caption on them.

No price, ranking or "free" on any picture: Google Play does not allow it.

## iPhone mockups

The whole flow of the game, each screen alone in an iPhone with its Dynamic
Island: on a transparent background (`clear`) and on the brick wall (`wall`).

```
IPHONE_SHOTS=ar flutter test test/tools/iphone_shots_test.dart
IPHONE_SHOTS=en flutter test test/tools/iphone_shots_test.dart
python tool/campaign/iphone.py "C:/Program Files/Google/Chrome/Application/chrome.exe" build/iphone-shots build/iphone-mockups
```

Add `IPHONE_DARK=1` for the dark theme (navy bar); those go to
`build/iphone-shots-dark`.

Not for the Google Play listing: use the store pictures there.
