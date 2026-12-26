# The rules play exactly as in the Omarchy version

The rules come over unchanged: the same Court units (one is 10 C64 pixels) and speeds, stepped 120 times a second whatever the frame rate. Their tests come over too. Seeded Matches recorded from the JavaScript rules are replayed in Lua with the same inputs, and the Ball, the Paddles and the Points are compared at every step. Retuning waits until the game plays the same, so that a mistake in the port can't pass for a tuning choice.

## Considered Options

- **Retuning for the new screen while porting.** Every difference in feel would then have two possible causes.

## Consequences

- The rules measure in Court units, and only the drawing knows about pixels.
- A Smash's hitstop is part of the rules, so it's counted in rules steps and not left to `effect.hitstop`, which stops `_update`.
- The random numbers behind a recorded Match must come out the same in Lua, so the rules use the Omarchy version's generator, not `math.random`.
