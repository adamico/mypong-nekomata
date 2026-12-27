# mypong

Pong with Twists, Smashes and Blocks, made with [Nekomata](https://github.com/nekomata-engine/nekomata), a 2D game engine for Lua.

It's being built: so far one player can play a whole Match against the CPU opponent, at four CPU levels or an Adaptive one that keeps Matches close, or two players on one keyboard or with gamepads, or practise in the Playground. Leave the title alone for 10 seconds and Attract mode plays a silent Match of two Adaptive CPU opponents: 1, 2 or 3 starts a game, and anything else goes back to the title. A lone player moves with W S or ↑ ↓ and Fires with Space or either Shift. With two, cyan has W S and Space, and orange ↑ ↓ and Right Shift. Hold Fire with a direction to Twist, and let go to Swing. 0 on the title gives the mouse to a player: the Paddle goes to the pointer, and holding the button and flicking Twists. H on the title shows every control, and Enter pauses. The [Omarchy version](https://github.com/adamico/omarchy-mypong-game) is complete.

## Play

Install the Nekomata version in [.nekomata-version](.nekomata-version) or a later one with the same major version, then run `nekomata run` in this folder.

`nekomata run sounds` opens the soundboard, which plays the versions of each Sound effect to choose between. Put the ones you pick in [sounds/picks.lua](sounds/picks.lua).

The game's words are in [GLOSSARY.md](GLOSSARY.md) and its design decisions in [docs/adr/](docs/adr).

## License

[MIT](LICENSE)
