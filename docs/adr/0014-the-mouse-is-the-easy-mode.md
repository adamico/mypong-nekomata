# The mouse is the easy mode

A Paddle steered by the mouse goes at once as far as the mouse moves, with no top speed and no acceleration, while a Paddle on the keys or a gamepad accelerates up to a top speed. The mouse is how a new player can reach every Ball; the keys are the harder, fairer control, and the CPU opponent plays by the keys' limits. Only one player can use the mouse.

The pointer is kept inside the game while the mouse plays, as in the Omarchy version, so a click never lands on another window. Nekomata can do that since 4.2.0. It lets go in the pause menu, and the game does on every other screen.

## Considered Options

- **Dropping the mouse.** New players would lose their easy mode.
- **Waiting for Nekomata to have a pointer grab.** The first release didn't, and let the pointer leave the window. The grab followed in 1.1.0.

## Consequences

- A Paddle in a Twist, Swing or Stagger stands still, and the mouse's aim stands still with it, as in the Omarchy version: the Paddle carries on from where it stood. So the aim follows how far the mouse moved (`input.mouse_delta()`, in Nekomata since 4.5.0) and not where the pointer is. The two part ways, and the pointer stops at the sides of the screen: taken from the pointer, the aim would get stuck short of an end after a few flicks.
- After a movement key took over, the mouse carries on from where the Paddle is too.
- In a browser the pointer is only held from the next click or key press, and Esc frees it as it pauses. While it's free the Paddle goes to the pointer itself, and jumps to it after a Stroke.
