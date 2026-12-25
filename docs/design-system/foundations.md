# Foundations

## Typography

- All text uses **Baloo Bhaijaan 2** (`BalooBhaijaan2`, variable font): 700 and
  800 for headings and buttons, normal weight for body text.
- `fontFamily` is set once in `app_theme.dart`. The heavy weights sit on these
  slots:
  `displayLarge/Medium/Small`, `headlineLarge/Medium/Small`, `titleLarge`,
  `labelLarge`. Soft second lines use `softText`.
- Use `Theme.of(context).textTheme.headlineMedium` etc. Do not set
  `fontFamily` by hand.

## Tokens (`GameTokens`)

Read with `GameTokens.of(context)`. A light and a dark instance are registered
on both themes.

| Group | Values |
|---|---|
| `spacing` | xs 4, sm 8, md 12, lg 16, xl 24, xxl 32 |
| `radius` | sm 10, md 16, lg 24, pill 999 |
| `button` | depth 5 px resting, 1 px pressed; min height lg 56, md 48 |
| `motion` | fast 120 ms, base 220 ms, slow 400 ms, `bounce` = `Curves.easeOutBack` |
| `reward` | gold `#F5B83D`, edge `#B7811A` (trophy chip) |
| colors | primary/secondary/disabled face, edge and on-color; focus ring; background glyph |

Button colors are derived from `AppColors`. Add new colors to `AppColors`;
never rename existing ones.

## Stage colours

A round screen starts with a coloured stage (`AppColors.stage*`). The colour
tells the players where they are before they read anything:

| Colour | Name | Meaning |
|---|---|---|
| Blue | `stageTalk` | Talking |
| Purple | `stageVote` | Voting |
| Green | `stageInnocent` | Innocent word card |
| Red | `stageImposter` | Imposter word card |
| Grey | `stageHidden` | Hidden word card, the same for both roles, and the result while it loads |
| Avatar colour, moving | `WaveBackdrop` | Round result, caught or escaped |

The result stage uses the colour behind the imposter's avatar
(`AvatarCatalog.backgroundOf`) as a slow wavy gradient. It looks the same when
the imposter is caught or escaped. The ring round the face tells them apart: red
(`error`) when caught, green (`success`) when escaped, with a thin white line so
it shows on any wave. Large red and green areas stay on the word card.

Colour is never the only sign: the words always say the same thing.

## Reduce-motion and battery rules

- `MediaQuery.disableAnimations` makes the background and the Home hero
  static (one frame, no ticker).
- The background also stops when the ticker mode is off, when the app is not
  `resumed`, and after 60 s without pointer input (any pointer resumes it).
- The background and `WaveBackdrop` (12 s loop) are built on `AmbientLoop`,
  which holds these rules.
- Any new endless animation must use `AmbientLoop`.
