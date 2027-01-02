# Agent notes

Read `NEKOMATA_AGENTS.md` first: how this engine's API, live reload and project
files work. `nekomata refresh` keeps it current, so this file holds what is
particular to this game.

## Notes for this game

Mode: code

mypong is a Pong with Twists, Smashes and Blocks. It began as a port of the Omarchy version
(`adamico/omarchy-mypong-game`), and its rules leave that version's with Pick-ups (ADR-0023). Use the
words in `GLOSSARY.md`, read `docs/adr/` before changing a rule, and read
`CODING_STANDARDS.md` before writing or reviewing code.

- **Rules**: `src/session.lua` is the one module that runs them (ADR-0015). Each step takes both
  players' inputs and returns events, listed at its top. `court`, `match`, `paddle`, `stroke` and
  `rally` came from the Omarchy version's files of the same name, `random` is its generator, `opening`
  times the Opening, and `measures` holds the sizes they and the drawing share. A Paddle's length is its own: ask it
  (`half_h`, `max_z`, `capsule_half`), and change it with `resize`.
- **Balls**: `Session.balls` lists those in play. `src/ball.lua` is one: its flight, its Fire look, a Block's slowness,
  who last returned it and the Paddles it's against. The `rally` holds what they share, and an event about a Ball has
  it as its `ball`. With two, the first to leave is a Lost Ball and the last a Miss (ADR-0024): `ball_left` in the Session.
  `src/split.lua` is how one becomes two.
- **Pick-ups**: `src/pickups.lua` says which one waits on the Net, when the next appears and what each player has, on
  random numbers of its own (ADR-0023). `src/pickup_kinds.lua` lists the kinds with what each does, and `src/pickup_view.lua`
  draws them. A new kind is an entry in each, which puts it in the Playground and on the Help page (`src/help/pickups.lua`,
  with room for four) too. The Session's `pickups = false` switches them off, for the tests and the simulated Matches only; else
  the Session needs `pickup_random`.
- **Simulated Matches**: `simulate.sh` plays Matches between CPU opponents (`simulate.lua`), with Pick-ups and without, and
  `tools/simulation_report.py` says what each kind changes. Run it before and after changing a number of theirs, and put both reports in the pull request.
- **Catch**: `src/catch.lua` is one, kept on the Ball it holds (`ball.catch`, and the Ball's speed is 0 meanwhile): where
  the Ball is on its Paddle, and when its player lets go. The Court catches it and lets go of it, and the Session's `let_go`
  does that from outside a Catch's own step, as when the other Ball Staggers that Paddle.
- **CPU opponent**: `src/cpu.lua` is shown the Court each step and returns an input like a player's.
  `cpu_plan` picks its Shot, `cpu_catch` what it does with a Catch, `cpu_aim` scores where a Shot sends the Ball, the waiting
  Pick-up included (`PICKUP_WORTH`), `cpu_levels` holds the CPU levels, and `cpu_sides` asks the CPU opponents
  of a Session, on its random numbers and never in a hitstop (ADR-0015), and tells them its events.
- **Adaptive CPU level**: `src/adaptive.lua` holds its rules, and saves nothing. `cpu_sides` decides who learns:
  only the CPU opponent of a one-player Match, or both in Attract mode, each into a state that's never saved. It
  remembers its last Shot on each Ball: one that wins a Lost Ball counts as having worked, as one that wins a Miss does, but
  a Lost Ball leaves the skill alone. `cpu_progress` tells the player of its new levels and keeps
  what it learnt, and `cpu_label` names the CPU levels and shows each CPU opponent's under the Court of a Match.
- **Online leaderboard**: `libraries/leaderboard.lua` alone opens a connection, and what's posted and when is in ADR-0022.
  It's a copy of [the library in Nekomata's repository](https://github.com/nekomata-engine/nekomata/tree/main/site/community/libraries/leaderboard):
  change it there first, then copy it, never here. `src/online.lua` holds its settings, when it may connect and what's saved of it,
  `scenes/leaderboard` is the screen, and `online_words` what the end screen says of it. `State.online` is its state.
  To try it, run the server on your machine (its README says how) and point `Online.SETTINGS.server` at it: `nekomata check`
  never connects.
- **Achievements**: `src/achievement_list.lua` lists them in the order of their screen and says what an entry holds. Each is a file
  in `src/achievements/` with its words and its rule, and its icon is in `src/achievement_icons.lua`, by its id. Never change an id: it's in
  players' saves. `src/achievement_rules.lua` hands them the Session's events and the CPU level now played, in one-player Matches only, and the Session doesn't know of
  it. `src/last_returns.lua` keeps the last Return of each Ball for those about how a Rally was won (`play.last_returns`).
  `src/achievement_book.lua` unlocks and counts what they earn, a count being saved after every Rally and as one is left: `State.achievements` is the library's book, and
  `State.saved.achievements` what's kept of it, whatever the rules version (ADR-0025). `scenes/achievements` is the screen, with room for twelve.
  `libraries/achievements.lua` is a copy of [the library in Nekomata's repository](https://github.com/nekomata-engine/nekomata/tree/main/site/community/libraries/achievements):
  change it there first, then copy it, never here. `src/achievement_popup.lua` tells what was unlocked, one at a time, and keeps
  its state in `State.popup`: between two Rallies only if the whole of it fits before the next Serve (`Session:until_serve`), then on the
  end screen.
- **Playground**: `src/playground.lua` is what each of its own controls does, by its name in
  `src/controls.lua`, `playground_hud` shows the Ball's speed and those controls, and `hitboxes` the shapes
  the Court's collisions use. The rules are the Session's.
- **Attract mode**: `src/scenes/attract.lua` plays it on the `play` scene, with a `silent` Feedback, under the title theme. The title goes
  there when it's left alone. `src/activity.lua` says whether anyone pressed or moved anything this frame, or came
  back from a pause: it's `State.activity`, and `Controls.update` tells it.
- **Scenes**: `src/scenes.lua` names them, and each has a file in `src/scenes/`. `State.scene` is
  the current one's name. `State.setup` is the kind of Session to play and who plays each side.
- **Title**: `src/title_rows.lua` holds its menu's rows, `title_menu` how moving and choosing work, and
  `logo` draws the name. The version in the corner is `src/version.lua`'s. A row's `choice` names its key in `src/controls.lua`. Seven rows show at a time, and it scrolls to the others.
- **Help**: `src/help_pages.lua` lists its pages, each a file in `src/help/`. List a control there only
  once it exists, and take the rules' numbers from the rules.
- **Prompts**: `src/prompt.lua` draws keys among words. Ask `Controls.prompt` which keys to show.
- **Pause menu**: it's Nekomata's, and `src/pause_menu.lua` alone puts items in it. Enter opens it, so
  Enter can't do anything else.
- **Saved data**: `src/saved.lua` says what's kept between visits, each entry with its default and
  its check. `src/scenes/play.lua` stores it once for all that a step changed, and once more if it's left in mid-Rally. The Highscore counts only under the rules version it was saved with (ADR-0022). It's `State.saved` while the game runs. `src/save_clearing.lua` notices the pause menu's
  "Clear Save Data", which Nekomata does without telling the game.
- **Time**: `src/clock.lua` turns frames into 120 rules steps a second, and hands each button
  change to a step exactly once. The game draws as often as the display shows a frame, up to `max_fps` in `main.lua`.
- **Devices**: `src/controls.lua` alone reads them, the mouse through `src/mouse.lua` and gamepads through
  `src/gamepads.lua`. `State.mouse` is the Session's, and `src/flick.lua` is the rule that points a Twist
  from its moves (ADR-0014). `src/devices.lua` decides which keys and gamepads play which side (ADR-0019) and
  which is in use, for prompts. It's `State.devices` while the game runs.
- **Drawing**: on a 480x270 screen at 12 pixels to a Court unit, blended between the last two
  steps. `src/scenes/play.lua` draws from the back to the front: `backdrop` (the `starfield`, the
  floor and the Backdrop), `pickup_view` (the Pick-up waiting and the Shields), `view` (the Net, Walls, Paddles and Balls, and a Magnet's tint), `impact` (under and over
  those pieces), `feedback` (what shows over the Court for a moment) and `hud` (the Points, Serves
  left, Rally length and tags). `soft_shapes` draws the Balls, their fading copies and the Paddles between two pixels, as
  `gfx.circ_fill` and `gfx.line_ex` can't, so that they move evenly at any speed.
- **Backdrop patterns**: `python3 tools/make_backdrop.py` draws their tiles into
  `images/backdrop.png`. Change the shapes there, never in the picture (ADR-0018).
- **Feedback**: `src/feedback.lua` turns each event into its Sound effect and its notice.
- **Impact**: `src/impact.lua` turns each event into its weight: screen shake, how a Paddle squashes
  or gives way, `sparks` and `ripples`. `growth` shows a Paddle growing and shrinking. `trail` is what each Ball leaves behind it. They use
  `math.random`, which the rules never do.
- **Sound effects**: `sounds/` is a project of its own, the soundboard, and holds what the game
  plays too (ADR-0021). `Effects.play` in `sounds/effects.lua` plays one, `sounds/picks.lua` says
  which version, and `sounds/instruments/` holds them all. The soundboard has Nekomata's own colours.
- **Recorded Matches**: `tests/recordings/` holds what the Omarchy version's own code did at every
  step, and `tests/recorded_matches.lua` replays it (ADR-0023). Never edit them. To add or change one,
  edit `tools/recorder/matches.js`, then run `node tools/record_matches.js <clone of omarchy-mypong-game>`.
- **Music**: `src/music.lua` alone decides what plays when. The songs are `songs/rally.lua`, for a Match, and
  `songs/title.lua`, a slower variation on it for the title, on the instruments in `instruments/`;
  `nekomata tools` edits them all. The Match's keeps out of the way of the Sound
  effects: its bass and drums sit mostly under them, its hats above, and its tunes are quiet and
  full of rests.
- **Colours**: the slots are named in `src/colours.lua`, never `gfx.COLOR_*` (ADR-0009). After
  changing a hex code there, run `python3 tools/make_palette.py` to write `palette.png`.

### Run and test

```bash
nekomata dev                    # plays the game, with live reload
./run_tests.sh                  # the tests, inside the engine without a window or sound
nekomata check .                # starts the game without a window, on the title screen
nekomata check --frames 1500 play_through.lua   # goes through every scene, the Playground, a short Match and Attract mode, without a window
nekomata check sounds           # the same for the soundboard
./simulate.sh                   # CPU Matches at each CPU level in about a minute, and how Pick-ups change them
nekomata dev sounds             # plays the soundboard; `nekomata tools sounds` edits its instruments
```

CI runs the tests and the checks on every pull request.

The oldest supported engine version is in `.nekomata-version`, and nowhere else. Run
`nekomata refresh` with that version, so that the manual and the API stubs describe what the
game can use.

### Release

`.github/workflows/release.yml` releases the version in `src/version.lua` once its notes are on `main`: it makes the builds, tags
the version and publishes them. So merging the notes is what releases, and only the author decides that. For each release:

1. Set the version in `src/version.lua`, which the title shows, and raise `android_version_code` in `main.lua` by one.
2. Run `nekomata export`. `export_exclude` in `main.lua` leaves the tests and the soundboard's own files out of the builds:
   a new Lua file or folder that only helps making the game goes in that list. An export takes every `.lua` file in the
   folder, in git or not. Play the desktop and web builds up to an end screen.
3. Check that the README's controls still match `src/help/`, and that nothing private was committed.
4. Last, add its notes in `docs/releases/v<version>.md`, in a pull request, and merge it.
5. Offer the version to Nekomata's community page with
   [its form](https://github.com/nekomata-engine/nekomata/issues/new?template=community_game.yml). The repository has to be public, and stay so.

The Android build is signed with Nekomata's debug key, which is all it needs outside the Play Store. Keep to it: a build
signed with another key can't update the game, so players would have to uninstall it and lose their saved data.

| The form asks | Answer |
| --- | --- |
| What is it? | A new game (later: a new version of a game on the site) |
| Title | mypong |
| Repository | https://github.com/adamico/mypong-nekomata |
| Folder | leave it empty |
| Commit or tag to publish | the new version's tag, after v1.1.0: up to that one, the site's copy would hold the tests |
| Nekomata version it runs on | 4.5.0 |
| What it is, in a sentence | Pong with Twists, Smashes and Blocks: wind your Paddle up, let it swing into the Ball and set it on fire, against a CPU opponent that adapts to you or a friend. |
| Name to credit | kc00l |
| Your link | https://github.com/adamico |
| Tags | pong, arcade, two players, gamepad |
| License | MIT |
| Rights | for the author to tick |

### Skills

The engineering skills rely on `docs/agents/`: `issue-tracker.md` (GitHub issues),
`triage-labels.md`, and `domain.md` (how to use `GLOSSARY.md` and the ADRs).
