# The mouse is the easy mode

A Paddle steered by the mouse goes straight to where the pointer is, with no top speed and no acceleration, while a Paddle on the keys or a gamepad accelerates up to a top speed. The mouse is how a new player can reach every Ball; the keys are the harder, fairer control, and the CPU opponent plays by the keys' limits. Only one player can use the mouse.

The pointer is not grabbed, so it can leave the window during a Match. The Omarchy version grabbed it, and Nekomata's Lua API has no way to.

## Considered Options

- **Dropping the mouse.** New players would lose their easy mode.
- **Adding a pointer grab to Nekomata first.** It would hold up the game for something players may not miss. It can still follow.

## Consequences

- A Paddle in a Twist, Swing or Stagger stands still. In the Omarchy version the mouse's aim stood still with it, so the Paddle did not jump when it was free again. Without the grab the pointer keeps moving meanwhile, so the Paddle can jump to it.
