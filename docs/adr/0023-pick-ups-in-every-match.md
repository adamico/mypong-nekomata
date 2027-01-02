# Every Match has Pick-ups, so the rules leave the Omarchy version's

Every Match has Pick-ups, which the Omarchy version never had. They reward aim: a Pick-up floats on the Court, the Ball flies through it, and the player who made the last Return collects it. It takes effect at once, so Fire stays the only button, and it only ever helps its collector. The rest of the rules stay as they came over: the same Court units (one is 10 C64 pixels) and speeds, stepped 120 times a second whatever the frame rate.

Matches recorded from the Omarchy version's JavaScript are still replayed in Lua and compared at every step, with Pick-ups switched off. Only the tests do that, and the simulated Matches (`simulate.sh`), which compare Matches with them and without. They no longer say how a Match must play. They catch a change to a Smash, a Block, a Side touch or the CPU opponent that nobody meant.

## Considered Options

- **Rules that play exactly as in the Omarchy version.** We did this while porting, so that a mistake in the port couldn't pass for a tuning choice, and dropped it once the port was released.
- **Pick-ups as an option on a Match.** It would have left today's Match as it is, but made two games to tune and two kinds of Points.
- **A Pick-up the Paddle has to catch.** It rewards reach more than aim, and the mouse's Paddle has no top speed (ADR-0014).
- **A Pick-up kept until its player uses it.** It needs a second button on every device.
- **Pick-ups that hurt the opponent.** Losing control for something you didn't do feels bad, and a Stagger already punishes.
- **Deleting the recordings, or recording new ones from this game.** The first loses the safety net. The second has to be done again after every change to a rule, and is what's left if a rule they cover is changed on purpose.

## Consequences

- Pick-ups draw their random numbers from a generator of their own, or the recordings would play other Matches. Whoever makes a Session with Pick-ups has to give it one.
- The rules use the Omarchy version's generator, never `math.random`, and the order of their random numbers stays the same.
- The rules measure in Court units, and only the drawing knows about pixels.
- A Smash's hitstop is part of the rules, so it's counted in rules steps and not left to `effect.hitstop`, which stops `_update`.
- Points from before Pick-ups can't be compared with Points after: the Online leaderboard starts a new list (ADR-0022), and the Highscore saved before is dropped.
