# Arena

| Section | Content | Action |
|---|---|---|
| Weekly challenges | Time left, gold progress bars, earned shields, streak, and counting rule | Pull to refresh |
| Cups | Running cups, standings, and finished cups. An invitation card appears when the list is empty. | Create a cup, join with a code, or open a cup |

- One scroll surface with content up to 600 px wide. The create and join buttons stack when their labels need more room.
- Each section has its own loading and retry states. Pull to refresh reloads both and gives one failure message if needed.
- Arena is the `/arena` tab. Each time it becomes visible, the shell records
  the view and checks whether challenges and cups need refreshing. Returning
  from cup details refreshes both sections immediately.
- Newly completed challenges are announced once on visible Arena or Play.
