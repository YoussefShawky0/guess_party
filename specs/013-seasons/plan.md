# 013 Seasons, coins and the month road

The server owns every number. The app sends an intent and draws the answer.

## Rules

- **Calendar.** All days are Africa/Cairo. A season is a row with `starts_on` and `ends_on` (inclusive).
- **Opening the app** gives 3 coins and 1 road step once a day.
- **Counted online games** use the Laurel rule: Online, room finished, at least 3 finalized rounds that I took part in, each with at least 3 different accounts.
- **Receipts.** When an Online room first becomes finished, by any path, the server writes one receipt per counted account: user, room, finished time, winner or not. It reads the final scores of that same transaction. Receipts survive room deletion and the deletion of other accounts. A failure while writing receipts must never stop a game from finishing. Settling reads receipts only and never locks a room.
- **Order.** Receipts are paid by `(finished_at, room_id)`. The day and the weekend come from `finished_at`, not from the sync.
- **Game coins.** The first 3 counted games of a day pay 5 to a winner and 3 to the others. Later games pay 2 and 1. A winner has the highest final score in the room, above zero. Ties all win.
- **Weekend steps.** A counted game played Thursday to Saturday gives 1 step, at most 2 per weekend.
- **Nothing before launch counts.** There are no receipts for older games and none are backfilled.
- **Road.** 30 steps per season. Steps 7, 14 and 21 give 12 coins, step 10 the gold name colour, step 20 that season's own frame (Royal in January), step 30 gives 150 coins. Every milestone crossed is granted, once.
- **Which road moves.** Decided for each step when it is settled: the season the player chose, while it is unfinished and has started. Otherwise the current season, then the newest unfinished past season. None: the step is dropped. `road_season_id` is the road the next step would move. Choosing a road settles waiting steps on the old road first.
- **Shop.** Price is the row price through the Cairo date `ends_on + 30`, then `ceil(price * 1.2)`. An item can be bought once, from `starts_on` on. A null or stale quoted price is refused.
- **Once only.** Unique keys: `(user, room)`, `(user, Cairo date)`, `(user, season, milestone)`, `(user, item)`. Coins move only with a new claim, in the same transaction. A refusal rolls back everything, the daily opening included.
- **Legendary.** Granted when the player owns every priced item of the season and finished its road. Checked after a purchase and after a step. Never sold.
- **Coins** are not sold, transferred or lost.
- **Shared-Device** play gives only the daily opening. Guests earn and spend coins like everyone else.

## January: `pharaohs`, 2027-01-01 to 2027-01-31

| id | kind | look id | price |
| --- | --- | --- | --- |
| `mummy` | avatar | `a50` | 75 |
| `hippo` | avatar | `a51` | 90 |
| `croc` | avatar | `a52` | 105 |
| `pyramid` | victory | `pyramid` | 170 |
| `cat` | legendary | `a53` | none |
| `royal` | frame | `royal` | none (step 20) |
| `gold` | name_color | `gold` | none (step 10) |

`gold` belongs to no season: later roads may grant it again without effect.

## Calls

All return the same snapshot, except the album. All run for `auth.uid()` only, under the advisory lock that `private.my_rewards` takes; the time is read once, after the lock. Every call except the album settles the day and the waiting receipts first. Refusals use errcode `P0001`.

| Call | Refusals |
| --- | --- |
| `sync_my_season()` | |
| `buy_season_item(p_item_id text, p_price integer)` | `ITEM_NOT_FOUND`, `ITEM_OWNED`, `PRICE_CHANGED`, `NOT_ENOUGH_COINS` |
| `set_my_road(p_season_id text)` | `ROAD_UNAVAILABLE` |
| `set_my_extras(p_name_color text, p_victory_id text)`; null keeps, `none` clears | `ITEM_LOCKED` |
| `get_friend_album(p_user_id uuid)` | `ALBUM_UNAVAILABLE` |

```json
{
  "server_now": "2027-01-20T18:00:00+00:00",
  "coins": 166,
  "road_season_id": "pharaohs",
  "name_color": "gold",
  "victory_id": null,
  "extras": ["gold"],
  "delta": {"coins": 3, "steps": 1, "milestones": []},
  "seasons": [
    {
      "id": "pharaohs",
      "starts_at": "2026-12-31T22:00:00+00:00",
      "ends_at": "2027-01-31T22:00:00+00:00",
      "status": "current",
      "steps": 13,
      "completed_at": null,
      "items": [
        {"id": "mummy", "kind": "avatar", "look_id": "a50", "price": 75, "owned": true},
        {"id": "hippo", "kind": "avatar", "look_id": "a51", "price": 90, "owned": false},
        {"id": "croc", "kind": "avatar", "look_id": "a52", "price": 105, "owned": false},
        {"id": "pyramid", "kind": "victory", "look_id": "pyramid", "price": 170, "owned": false},
        {"id": "cat", "kind": "legendary", "look_id": "a53", "price": null, "owned": false},
        {"id": "royal", "kind": "frame", "look_id": "royal", "price": null, "owned": false}
      ]
    }
  ]
}
```

- `status` is `upcoming`, `current` or `past`. Upcoming seasons have `items: []`. `ends_at` is exclusive.
- `delta` is everything this one call earned: coins without purchases, steps, and road milestones such as `{"season_id": "pharaohs", "step": 7}`. Zero and empty on a repeat.
- The album needs an accepted friendship and no block in either direction. Every denial looks the same. It changes nothing and takes no account lock. It returns `{"seasons": [{"id", "completed_at", "items": [{"id", "kind", "look_id", "owned"}]}]}` for started seasons. It never carries coins or steps.
- The app skips season, item and kind ids it does not know. A missing function hides the entries.

## Looks

- Avatar ids from `a50` up are season avatars. `private.reward_appearance` lets one through only when that account owns it, else it uses the fallback. Shared seats never carry one. That holds for metadata, create, join, rejoin, rematch, friend cards and cups. Rows that already hold `a50` or above are cleared first. Old `get_my_rewards` keeps its exact shape and its seven items.
- `set_my_frame('royal')` works when owned.
- A season avatar the player owns is a valid Flame fallback.
- `players` gains `name_color` and `victory_id`, frozen with the avatar and frame when the game starts, on the same seats. Clients cannot write either column.

## Not in this change

The permanent coin shop, the themed waiting room and real-money purchase of the set.
