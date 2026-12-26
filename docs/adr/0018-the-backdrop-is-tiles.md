# The Backdrop is animated tiles, not a shader

The four Backdrop patterns are repeating 64×32 tiles of 8 frames each, as in the C64 game, over a simple drifting starfield. The Omarchy version draws them with a shader on the Court, but Nekomata's shaders only run on the whole finished picture. The frames still go by faster as the Rally speeds up.

## Considered Options

- **Lines redrawn by Lua every frame.** Smoother, but many draw calls for something faint.
- **Waiting for a shader that paints one area.** [nekomata#558](https://github.com/nekomata-engine/nekomata/issues/558) explores one. The game doesn't wait for it, and can switch if it's built.
- **Only the stars.** The Backdrop shows a new Serve and the Rally's speed, so it does more than decorate.
