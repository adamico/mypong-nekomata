# The Court is flat, seen from above, and drawn by code

The Omarchy version is 3D. This one shows the Court flat from above on a 480×270 screen, at 12 pixels to a Court unit, with drop shadows and raised Walls for a little depth. Code draws everything, with no sprites, so a Paddle can turn smoothly to any angle. The Twist's angle is what a player reads most, and it reads best from above.

## Considered Options

- **A tilted Court drawn with triangles.** The closest to the 3D version, but the most work and less crisp in pixel art.
- **Nekomata's default 320×180.** A full Twist turns the Paddle only about 30°, which looks jagged on a Paddle 6 pixels wide.
- **640×360.** The top of the range Nekomata is tested at, and its text and menus look small there.
