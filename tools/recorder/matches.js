'use strict';

// The Matches to record, each to tests/recordings/<name>.txt. After a change here, run tools/record_matches.js: the
// tests find a new recording by themselves.
//
//   name   what it shows
//   kind   'match', 'playground' or 'attract', whose sides are both 'cpu' and get a random skill from the seed
//   sides  who plays cyan's and orange's: a scripted player from players.js, or 'cpu' for the CPU opponent
//   starts who starts on each side, if not them: a scripted player plays only while the side is a player's
//   controls  the Playground's own controls pressed, each a step and a name from record.js
//   level  the CPU level, from 0 (Rookie) to 4 (Adaptive), when there's a CPU opponent: its decisions are replayed
//          from the seed
//   adaptive  what an Adaptive CPU opponent knows at the start: its `skill`, and its `book` of [tries, Misses]
//   seed   of the rules' random numbers
//   steps  how long to record, at 120 a second, unless the Match ends first
//
// Keep a recording short: rounding differences between the languages grow with every Return, until the next Serve.

const { shots, rallies } = require('./players.js');

module.exports = [
  { name: 'plain_returns', kind: 'match', seed: 1, steps: 4800,
    sides: [shots('miss', 'plain', 'english', 'english', 'plain'), shots('plain', 'english', 'plain', 'plain', 'miss')] },
  { name: 'smashes', kind: 'match', seed: 2, steps: 4800,
    sides: [shots('smash3', 'plain', 'smash1', 'smash2', 'smash3', 'plain'), shots('smash2', 'plain', 'smash1', 'held', 'miss')] },
  { name: 'blocks', kind: 'match', seed: 3, steps: 4800,
    sides: [shots('smash3', 'block1', 'smash2', 'smash3'), shots('block3', 'plain', 'block2')] },
  // A Smash at 3 Speed steps is the slowest that Staggers: one at 2.5 doesn't.
  { name: 'staggers', kind: 'match', seed: 8, steps: 4800,
    sides: [shots('smash3', 'plain', 'smash3', 'smash2', 'plain'), shots('smash3', 'plain', 'side', 'smash3', 'plain')] },
  { name: 'side_touches', kind: 'match', seed: 12, steps: 4800,
    sides: [shots('smash3', 'side', 'side', 'side'), shots('smash3', 'side', 'plain')] },
  { name: 'english_at_speed', kind: 'match', seed: 7, steps: 3600,
    sides: [shots('smash3', 'english', 'end'), shots('smash3', 'end', 'english')] },
  // Two Rallies of 2 Returns and one of 1 leave the Points level, so after nine there's an Extra Serve: an Ace.
  { name: 'extra_serve', kind: 'match', seed: 5, steps: 12000,
    sides: [rallies(2, 2, 1, 2, 2, 1, 2, 2, 1, 0), rallies(2, 2, 1, 2, 2, 1, 2, 2, 1, 0)] },
  { name: 'playground_end_walls', kind: 'playground', seed: 6, steps: 4800,
    sides: [shots('miss', 'smash3', 'plain', 'block1', 'miss'), shots('miss', 'plain', 'smash2')] },
  // Who plays each side, the CPU level and the Serve changed by hand: with one player, two and none, in a Rally, as
  // the Ball waits and in the Opening.
  { name: 'playground_by_hand', kind: 'playground', level: 1, seed: 31, steps: 6000, starts: ['player', 'cpu'],
    sides: [shots('plain', 'smash3', 'english'), shots('smash2', 'plain')],
    controls: [[30, 'serve_again'], [600, 'faster'], [900, 'cpu_level'], [1000, 'serve_again'], [1010, 'slower'],
      [1400, 'cyan_side'], [2000, 'serve_again'], [2030, 'faster'], [2031, 'faster'], [2500, 'orange_side'],
      [2900, 'orange_side'], [3200, 'serve_again'], [3600, 'cyan_side'], [3800, 'serve_again'], [4000, 'cyan_side'],
      [4300, 'serve_again'], [4700, 'slower'], [5000, 'orange_side'], [5000, 'faster'], [5400, 'cyan_side'],
      [5400, 'serve_again']] },
  // The speed set by hand up to its most, then sped up by Smashes to the Rally's own, then set back to its most.
  { name: 'playground_top_speed', kind: 'playground', seed: 32, steps: 1900,
    sides: [shots('smash3'), shots('smash3')],
    controls: [...Array.from({ length: 22 }, (_, i) => [300 + i * 10, 'faster']), [1880, 'faster']] },
  { name: 'cpu_rookie', kind: 'match', level: 0, seed: 21, steps: 4800, sides: [shots('plain', 'english', 'smash2'), 'cpu'] },
  { name: 'cpu_club', kind: 'match', level: 1, seed: 22, steps: 4800, sides: [shots('plain', 'english', 'smash3'), 'cpu'] },
  { name: 'cpu_pro', kind: 'match', level: 2, seed: 23, steps: 4800, sides: [shots('smash3', 'plain', 'english'), 'cpu'] },
  { name: 'cpu_champion', kind: 'match', level: 3, seed: 24, steps: 4800, sides: [shots('smash3', 'smash3', 'english'), 'cpu'] },
  { name: 'cpu_on_both_sides', kind: 'match', level: 2, seed: 25, steps: 4800, sides: ['cpu', 'cpu'] },
  { name: 'cpu_adaptive', kind: 'match', level: 4, seed: 42, steps: 7200,
    adaptive: { skill: 1.4, book: {
      shot: { plain: [12, 1], smash: [6, 3], place: [5, 1], ricochet: [4, 3] }, side: { up: [16, 6], down: [11, 2] },
    } },
    sides: [shots('miss', 'smash3', 'english'), 'cpu'] },
  // Two Adaptive CPU opponents, each learning on its own.
  { name: 'attract_mode', kind: 'attract', seed: 118, steps: 9600, sides: ['cpu', 'cpu'] },
];
