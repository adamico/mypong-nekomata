# Points go to Nekomata's online leaderboard, once the player signs

A one-player Match's Points can be posted on Nekomata's [leaderboard server](https://github.com/nekomata-engine/leaderboard), which the engine's website lets its games reach. It keeps each player's best and gives everyone the top 10. What counts is what counts for the Highscore: a one-player Match, won or lost, at any CPU level.

Nothing is sent until the player signs with three letters. The end screen offers that in a line and never stops to ask, so someone mashing Fire can't agree by accident and no one has to say no. From then on every one-player Match is posted, until the player stops, which removes their entry.

Nekomata's leaderboard library opens the connection, and nothing else does. `libraries/leaderboard.lua` is a copy of the file in the engine's repository: what doesn't fit mypong is changed there first, never in the copy. It keeps what the server has yet to take, sends it when it can, and shows no error. `src/online.lua` gives it mypong's settings, puts what it keeps in the saved data, and says when it may connect: a Session never starts a connection. mypong draws the top 10 and the letters, plays their sounds and reads their keys.

## Considered Options

- **A list for each CPU level.** The server has one list for each game. In simulated Matches the weakest CPU opponent didn't give the most Points, since they come from long Rallies, so one list is fair enough. The Adaptive CPU level has no fixed strength to file a Match under anyway.
- **A question after the first Match.** More players would post, but it needs a guard against mashing, and an answer to keep.
- **Posting the Highscore from before this version.** The server refuses Points made too fast, and how long that Match took was never saved.

## Consequences

- The server counts waves, for other games. A Match is sent as wave 1, and its ceiling and shortest time are in the server's `src/games.js`.
- The player's id works as a password for their entry. "Clear Save Data" loses it, and their entry then stays online. Stopping first removes it.
- If Points come to be earned another way, raise `rules` in `Online.SETTINGS`, in the server's `src/games.js` first: each rules version has a list of its own. The Highscore starts again too, as it's saved with its rules version. Points that still wait from another rules version are dropped.
- Deploy the server before the game is released. Until then it refuses the new rules version, and the game drops the Points it refused.
- Rules version 1 is that of versions 1.1.0 and 1.1.1, and 2 came with Pick-ups (ADR-0023). Older copies of the game still post to their own list and show it. Stopping removes a player's entries from every list.
- A modified game can post Points no one made. The server's owner can delete them.
