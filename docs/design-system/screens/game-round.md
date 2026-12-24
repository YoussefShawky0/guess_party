# Game round

Rules and tests: `specs/012-game-rounds/plan.md`.

| Screen | Stage | Middle | Action |
|---|---|---|---|
| Talking, shared phone | Blue, big ring timer | Faces in speaking order; the starter moves one seat each round | "Finish talking" |
| Voting, shared phone | Purple, whose turn it is, small timer | Suspect faces without the voter | "Vote for (name)", small skip link that asks first |
| Talking, online | Blue, word card and timer | Chat fills the rest | Host only: "Vote now" |
| Voting, online | Purple, word card and timer | Suspect faces, then a calm waiting state | "Vote for (name)" |
| Result, both modes | Moving wave in the imposter's avatar colour, the same if caught or escaped. The face has a red ring when caught, a green one when escaped | Ranking with the points won in this round | Next round, or the gold final leaderboard |

- The starting speaker never depends on who the imposter is, because that would
  be a clue.
- A correct vote gives 10 points even when the imposter escapes. An imposter who
  escapes gets 20.
