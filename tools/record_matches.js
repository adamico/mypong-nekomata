#!/usr/bin/env node
'use strict';

// Records Matches from the Omarchy version's own rules, for the tests to replay (ADR-0017), into tests/recordings/.
// tools/recorder/matches.js says which. It needs Node and a clone of adamico/omarchy-mypong-game with no changes.
//
// Usage: node tools/record_matches.js [the clone, or ../omarchy-mypong-game]

const { execFileSync } = require('node:child_process');
const fs = require('node:fs');
const path = require('node:path');
const { record } = require('./recorder/record.js');
const matches = require('./recorder/matches.js');

const root = path.join(__dirname, '..'), folder = path.join(root, 'tests/recordings');
const source = path.resolve(process.argv[2] ?? path.join(root, '../omarchy-mypong-game'));
const git = (...args) => execFileSync('git', ['-C', source, ...args], { encoding: 'utf8' }).trim();

if (!fs.existsSync(path.join(source, 'src/play.js'))) throw new Error(`the Omarchy version isn't in ${source}`);
if (git('status', '--porcelain', '--', 'src', 'index.html')) throw new Error(`${source} has changes: record from a clean clone`);
const madeFrom = `Made by tools/record_matches.js from omarchy-mypong-game ${git('rev-parse', '--short=12', 'HEAD')}. Don't edit.`;

const made = matches.map(match => ({ name: match.name, ...record(source, match, madeFrom) }));
fs.rmSync(folder, { recursive: true, force: true });
fs.mkdirSync(folder, { recursive: true });
for (const { name, text, steps, counts } of made) {
  fs.writeFileSync(path.join(folder, `${name}.txt`), text);
  console.log(`${name}: ${steps} steps, ${Math.ceil(text.length / 1024)} KB\n  ${Object.entries(counts).map(([what, n]) => `${what} ${n}`).join(', ')}`);
}
fs.writeFileSync(path.join(folder, 'index.txt'), made.map(({ name }) => name + '\n').join(''));
