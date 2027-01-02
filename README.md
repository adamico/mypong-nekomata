# mypong

Pong with Twists, Smashes and Blocks: wind your Paddle up, let it swing back into the Ball, and set the Ball on fire. Play against the CPU opponent or a friend.

![A Rally against the CPU opponent: cyan winds up, Smashes the Ball and wins the Serve](docs/play.gif)

Made with [Nekomata](https://github.com/nekomata-engine/nekomata), a 2D game engine for Lua. It began as a port of the [Omarchy version](https://github.com/adamico/omarchy-mypong-game), itself a version of the Commodore 64 game mypong.

## How to play

- **Make long Rallies.** When the Ball gets past a Paddle, both players earn Points for their Returns in that Rally: 10 each if the other player missed, 5 if you did.
- **A Match lasts 9 Serves**, and the most Points wins. If they're level, there are Extra Serves until they aren't.
- **Touch every Serve.** One that no one touches is an Ace: it gives the other player 50 Points, and the Serve is taken again.
- **Aim** with the part of the Paddle that meets the Ball, and by moving as you hit it.
- **Twist**: hold Fire with up or down, and the Paddle winds up on the spot. Let go just before the Ball arrives to Swing.
- **Smash** with the lit half of the turned Paddle: the Rally speeds up for good, by more the longer you wound up. A fast enough Smash Staggers whoever can't Smash or Block it.
- **Block** with the dark half: the Ball leaves slowly.
- **Collect Pick-ups**: after every 6 Returns one appears on the Net. Send the Ball through it and it's yours until it's used up or the Rally ends. A Shield closes your end of the Court and sends back one Ball you miss. A Magnet makes your next plain Return a Catch: carry the Ball on your Paddle, then tap Fire to let go, or Twist and release to Smash or Block it, within 1.5 seconds. A Long Paddle makes your Paddle half as long again. A Split makes the Ball two, both flying at the other player: the first one out is a Lost Ball, worth 50 Points to whoever didn't let it past, and the Rally goes on with the other.

The CPU opponent has four CPU levels, Rookie to Champion, and Adaptive, which steps up as it Misses and eases off as you do. All but Rookie aim for Pick-ups. The Playground is for practice, with no Points and Walls at both ends. Your Highscore, Achievements and settings are kept between visits.

## Achievements

Press A on the title to see the Achievements: feats to do in a one-player Match, each with how to get it. Regular, for 1,000 Returns over all your Matches, shows how many you have. A pop-up tells you of a new one once the Rally is over. Once one is yours, only "Clear Save Data" in the pause menu takes it away.

## Online top 10

Press L on the title or after a Match to see the most Points anyone has posted in a one-player Match. To post yours, choose "Post my Points" there and sign with three letters: from then on the game posts every one-player Match, and the list keeps your best.

Nothing is sent before you sign. Then the game sends your letters, your Points, how long the Match took, and a random number that stands for you, and everyone can see the letters and the Points. "Stop posting" removes your entry. Do that before you clear the save data, or the entry stays. Without a network, your best Points wait and go out later.

## Controls

The help, H on the title, shows them too.

| | Move | Fire |
| --- | --- | --- |
| One player | W S or ↑ ↓ | Space or Shift |
| Two players: cyan | W S | Space |
| Two players: orange | ↑ ↓ | Right Shift (either Shift in a browser) |
| Gamepad | d-pad or left stick | A or right trigger |
| Mouse | the Paddle follows the mouse | hold the button and flick up or down |

- **Gamepads**: with two players, the first gamepad pressed is orange and the second cyan. A side with no gamepad keeps its keys. A and B are the buttons of an Xbox gamepad: the bottom one and the right one.
- **Mouse**: the easy way to steer. Press 0 on the title to give it to player 1, player 2 or no one. The pointer stays inside the game while you play: pause to free it.

| On the title | |
| --- | --- |
| 1, 2 or 3 | One player, two players or the Playground |
| D | CPU level |
| 0 | Who has the mouse |
| L | Online top 10, or Y on a gamepad |
| A | Achievements |
| H | Help |
| ↑ ↓ or W S and Space, or a gamepad and A | Move through the menu and choose; ← → change a setting |

| During play | |
| --- | --- |
| Enter, Esc or P, or Start | Pause: volumes, back to title |
| Shift + M | Sound on or off, anywhere |
| Space or X, or A or B | When a Match is over: play again, or back to title |
| L, or Y | When a Match is over: online top 10 |
| 1, 2 or 3 | When a Match is over: one player, two players or the Playground |

| In the Playground | |
| --- | --- |
| 1 or 2 | Player, CPU or empty, for each side |
| D | CPU level |
| R | Serve again, at a Serve's speed |
| − + | The Rally's speed |
| U | Change the Pick-up on the Net: each kind, then none |
| H | Show where the Ball can touch |
| X, or B | Back to title |

Leave the title alone for 10 seconds and two CPU opponents play a Match, without Sound effects.

### On Android

**You need a gamepad or a keyboard for now: there are no touch controls.** The Playground's own controls, except going back to the title, need a keyboard. The game needs Android 9 or newer.

## Run it from source

Install [Nekomata](https://github.com/nekomata-engine/nekomata#readme) 4.5.0 or a later 4.x, then in this folder:

```bash
nekomata run          # play
nekomata dev          # play with live reload
nekomata run sounds   # the soundboard: every version of each Sound effect
./run_tests.sh        # the tests, without a window or sound
nekomata export       # desktop, web and Android builds, in export/
```

The web build has to be served, for instance with `python3 -m http.server` in its unzipped folder: it doesn't run from a file.

[AGENTS.md](AGENTS.md) explains how the code is laid out and how to release a version, [GLOSSARY.md](GLOSSARY.md) defines the game's words, and [docs/adr/](docs/adr) keeps the design decisions.

## Credits

By [kc00l](https://github.com/adamico), with help from AI coding agents. The code makes all the art and sound.

## License

[MIT](LICENSE)
