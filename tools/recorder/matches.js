'use strict';

// The Matches to record, each to tests/recordings/<name>.txt. After a change here, run tools/record_matches.js: the
// tests find a new recording by themselves.
//
//   name   what it shows
//   kind   'match' or 'playground'
//   sides  who plays cyan's and orange's: a scripted player from players.js, or 'cpu' for the CPU opponent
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
];
