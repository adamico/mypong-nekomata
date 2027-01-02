# Achievements are for good, and the Session knows nothing of them

The game has twelve Achievements. Each is a feat beyond what playing already brings, never a move tried once. Only one-player Matches earn them, and only by what the player does, so neither a friend, nor the Playground, nor the CPU opponent can hand one over. One is the player's the moment it's done, even if the Match is then abandoned, unless it's about a whole Match.

Once unlocked, they stay. The Highscore starts again when the rules change (ADR-0022), as its Points can't be compared any more, but a feat done is still done. Only "Clear Save Data" removes them. Their ids are in players' saves, so an id never changes, and is never used again for another Achievement. Names and wording can change.

One module beside the Session, `src/achievement_rules.lua`, decides what's earned. It's handed the events of each step, as the Feedback is, and neither the Session nor the other rules know of it (ADR-0015). It draws, saves and plays nothing, so the tests play a Match through the Session's step and check what was earned.

Nekomata's achievements library keeps which are unlocked and how far the counts are. `libraries/achievements.lua` is a copy of it, unchanged, as the leaderboard's is: what doesn't fit mypong is changed there first.

A pop-up never shows with the Ball in play. It waits for the pause between two Rallies and has to fit in it whole, or it waits for the next one. Those of the last Rally show on the end screen.

## Considered Options

- **Achievements that teach the moves**, as for a first Smash or a first Pick-up. They're just playing the game.
- **Secret ones, or ones that need a CPU level.** Each shows how to get it, so there's something to aim for, and only Dethroned asks for a CPU level, the fixed Champion.
- **Dropping them with the Highscore when the rules change.** Players would lose what they did for a change they didn't ask for.
- **The Session saying what was earned.** Its rules would then hold what only a one-player Match needs.

## Consequences

- If a change of the rules makes one easier, those who had it before keep it. An update that lowers a goal unlocks it for whoever had already reached it.
- "Clear Save Data" during a Match also clears what the rules remembered of it. A run of Three Strikes starts again. Spotless and Cold Hands ask what didn't happen in a Match, which can't be known any more, so they have to wait for the next one. The others can still be earned in this one.
- What was done before version 1.2.0 doesn't count: it was never saved.
