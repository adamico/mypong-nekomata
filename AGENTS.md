# Agent notes

Read `NEKOMATA_AGENTS.md` first: how this engine's API, live reload and project
files work. `nekomata refresh` keeps it current, so this file holds what is
particular to this game.

## Notes for this game

Mode: code

mypong is a Pong with Twists, Smashes and Blocks: a port of the Omarchy version
(`adamico/omarchy-mypong-game`) whose rules must play exactly the same (ADR-0017). Use the
words in `GLOSSARY.md`, read `docs/adr/` before changing a rule, and read
`CODING_STANDARDS.md` before writing or reviewing code.

- **Rules**: `src/session.lua` is the one module that runs them. Each step takes both players'
  inputs and returns events. `court`, `paddle`, `stroke` and `rally` are the Omarchy version's
  files of the same name, and `measures` holds the sizes they and the drawing share.
- **Time**: `src/clock.lua` turns frames into 120 rules steps a second, and hands each button
  change to a step exactly once.
- **Devices**: `src/controls.lua` alone reads them.
- **Drawing**: `src/view.lua`, on a 480x270 screen at 12 pixels to a Court unit, blended between
  the last two steps.
- **Sound effects**: `sounds/` is a project of its own, the soundboard, and holds what the game
  plays too (ADR-0021). `Effects.play` in `sounds/effects.lua` plays one, `sounds/picks.lua` says
  which version, and `sounds/instruments/` holds them all. The soundboard has Nekomata's own colours.
- **Colours**: the slots are named in `src/colours.lua`, never `gfx.COLOR_*` (ADR-0009). After
  changing a hex code there, run `python3 tools/make_palette.py` to write `palette.png`.

### Run and test

```bash
nekomata dev                    # plays the game, with live reload
./run_tests.sh                  # the tests, inside the engine without a window or sound
nekomata check --frames 900 .   # starts the game without a window, long enough for a Serve
nekomata check sounds           # the same for the soundboard
nekomata dev sounds             # plays the soundboard; `nekomata tools sounds` edits its instruments
```

CI runs the tests and both checks on every pull request.

The oldest supported engine version is in `.nekomata-version`, and nowhere else. Run
`nekomata refresh` with that version, so that the manual and the API stubs describe what the
game can use.

### Skills

The engineering skills rely on `docs/agents/`: `issue-tracker.md` (GitHub issues),
`triage-labels.md`, and `domain.md` (how to use `GLOSSARY.md` and the ADRs).
