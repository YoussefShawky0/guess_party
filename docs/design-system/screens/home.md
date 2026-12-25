# Play

`/home` is the Play tab. Its scroll starts with the full-width CrewScene
behind the status bar and a round settings button at the top end. The scene
uses at most 54% of the screen height, 45% below 700 px, so the two room
buttons are visible on a 360 × 640 phone.

The primary button opens Create Room and the secondary button opens Join Room.
The single `HomeNowCard` slot sits below them and takes no height when empty.
Its callbacks switch to Arena, push a cup, or go to a joined waiting room.
The How to Play link sits in the middle of the space left under the card.

The shell refreshes the user, friends, challenges and cups when Play becomes
visible. Avatar repair checks ownership and trial status on Play. The trial
expiry message closes when the player leaves the tab.
