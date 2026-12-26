# A fixed palette, not Nekomata's default

The game draws in one fixed palette, saved as `palette.png`, instead of Nekomata's default PICO-8 colours: black and white, with hues from the C64's own palette (Colodore), a few of them lifted so they read on a dark Court. A few dark shades are added for the shadows. They are the Omarchy version's colours, so the two sides, their Points and the Fire look stay as players know them. That version chose them over following the desktop's theme (its own ADR-0009).

## Consequences

- `gfx.COLOR_*` names the PICO-8 slots, so the game names its own slots.
- Nekomata's pause menu keeps its own colours.
