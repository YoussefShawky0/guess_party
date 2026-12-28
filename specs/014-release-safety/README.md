# Release safety

The app reads the Android or iOS minimum through
`get_minimum_app_version(p_platform text)`. Both platforms start at `0.0.0`.
Unknown platforms and null input also return `0.0.0`. Only database operators
can change the stored minimums.

Every ten minutes, Supabase Cron selects up to five abandoned Online rooms by
oldest activity and processes them in room ID order. A waiting room gets 60
minutes and an active room gets 120 minutes. The newest public or private
heartbeat from any online player protects the room. When no online heartbeat
is available, the sweep uses the latest room or seat creation time to give new
rooms and seats their full window. A round that began or was scored counts as
activity too, so a game goes on even when heartbeats fail. Offline heartbeat
timestamps do not count.

The sweep skips busy rooms and checks again after taking the room lock.
The existing presence reconciliation finishes the room with its scores and
rounds intact. The Seasons trigger records any receipts earned from already
finalized rounds. Shared-Device rooms are outside the sweep. A separate daily
job clears completed Cron run records older than seven days.
