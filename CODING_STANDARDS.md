# Coding standards

How code is written in `main.lua`, `src/` and `tests/`, beyond the Lua style and reload rules in `NEKOMATA_AGENTS.md`. Each rule's reason is in the ADR it cites.

## Files

- A module does one job, and new behaviour gets a file of its own. `main.lua` only connects them.
- A class has its own module, which returns it: objects in `State` then follow a live reload. No closures of ours in `State`.
- Mutable state lives in `State`, never in a module. The exception is what has to be forgotten on a live reload: the Music's song, which the reload stops, and whether the pause menu has our item, which must be given the new code. That's a module's `local`, with a comment saying why.
- A file starts with a comment that says what it's for.

## Rules

- The rules never use `gfx`, `input`, `synth`, `song`, `music`, `effect` or `neko`. `tests.lua` takes those away while it runs the test files it lists in `RULES`.
- A rule returns an **outcome**: a table saying what happened, or, for a step in which several things can happen, a list of them as **events**, each a table with a `type`. Its caller plays the sound and the looks from it.
- Rules ported from the Omarchy version keep its floating-point operations in the same order, and use `src/js_math.lua` where Lua's maths would round differently (ADR-0023).
- The rules' random numbers come from the source the Session is given, never from `math.random` (ADR-0023).
- Rules measure in Court units: `x` across the Court, `z` down it. Only `src/view.lua` turns them into pixels (ADR-0023).
- Players are 1 (cyan) and 2 (orange); sides are -1 (left, cyan's) and 1 (right, orange's).

## Names and comments

- Names use the words in `GLOSSARY.md`. JavaScript names become `snake_case`: `sideTouch` is `side_touch`.
- A comment sits directly above a function and says what it does, or why, in the glossary's terms. A function whose name says it all needs none.
- A decision behind the code is recorded as an ADR in `docs/adr/`.

## Tests

- One file per module in `tests/`, listed in `tests.lua`. The modules of a feature of the rules can be tested through the Session's step instead, in `session_<feature>` files. Every module is reached by a test. It returns a table of tests by name, and a name is a sentence about what a player would notice.
