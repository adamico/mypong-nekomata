# mypong

Pong with Twists, Smashes and Blocks, made with [Nekomata](https://github.com/nekomata-engine/nekomata), a 2D game engine for Lua.

It's being built: so far two players on one keyboard can knock the Ball back and forth, and Smash and Block it. Cyan moves with W and S, orange with ↑ and ↓. Hold Fire (Space, or Right Shift for orange) with a direction to Twist, and let go to Swing. The [Omarchy version](https://github.com/adamico/omarchy-mypong-game) is complete.

## Play

Install the Nekomata version in [.nekomata-version](.nekomata-version) or a later one with the same major version, then run `nekomata run` in this folder.

`nekomata run sounds` opens the soundboard, which plays the versions of each Sound effect to choose between. Put the ones you pick in [sounds/picks.lua](sounds/picks.lua).

The game's words are in [GLOSSARY.md](GLOSSARY.md) and its design decisions in [docs/adr/](docs/adr).

## License

[MIT](LICENSE)
