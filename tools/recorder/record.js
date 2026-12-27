'use strict';

// Records one Match of the Omarchy version, as the text that tests/recording.lua reads and describes.

const { openPage } = require('./page.js');
const { still } = require('./players.js');

const COLOURS = ['cyan', 'orange'];
// Keys that work for each side with one player or two.
const KEYS = [{ up: 'KeyW', down: 'KeyS', fire: 'Space' }, { up: 'ArrowUp', down: 'ArrowDown', fire: 'Enter' }];
// The Playground's own controls, by their names in src/controls.lua.
const CONTROLS = {
  cyan_side: 'Digit1', orange_side: 'Digit2', serve_again: 'KeyR', faster: 'Equal', slower: 'Minus', cpu_level: 'KeyD',
};
const DT = 1 / 120;

// What the recorder reads from the page and does to it, run among its scripts so that it sees their variables.
const PROBE = `({
  get ball() { return ball; }, get paddles() { return paddles; }, get rally() { return rally; }, get match() { return match; },
  get court() { return court; }, get inputs() { return inputs; }, get serveTo() { return serveTo; },
  get pattern() { return backdropStage + 1; }, get frozen() { return hitstop > 0; }, get score() { return score; },
  get who() { return ctrl; },
  // The CPU opponent that learns, if there is one: at the Adaptive level, in a one-player Match.
  get learner() { return cpuLevel === CPU_ADAPTIVE && players === 1 && ctrl[0] === 'player' ? cpuSavedAdaptive : null; },
  // Attract mode stays in play while its result shows.
  get inPlay() { return inPlay() && phase !== 'done'; }, get introT() { return introT; },
  // Each side's skill in Attract mode.
  get skills() { return ATTRACT() ? cpus.map(cpu => cpu.skill) : null; },
  // Serving again in the Playground cuts the Opening's wait for the first Serve short.
  get phase() {
    return introT < INTRO_T && phaseT > (PLAYGROUND() ? PLAYGROUND_SERVE_PAUSE : SERVE_PAUSE) ? 'opening' : phase === 'done' ? 'out' : phase;
  },
  arrivals: [
    ['serves_in', INTRO_DOT_AT + (MATCH_SERVES - 1) * INTRO_DOT_GAP + INTRO_DOT_POP],
    ['paddles_in', INTRO_PADDLE_AT + INTRO_PADDLE_POP + INTRO_PADDLE_GROW], ['ball_in', INTRO_T]],
  // Attract mode's CPU opponents draw their skill as it starts. A new one-player or two-player Match says itself who plays each side, so they're set again after it starts.
  start(count, sides, level) { players = count; ctrl = [...sides]; cpuLevel = level; startRound(count ? 'playing' : 'attract'); ctrl = [...sides]; },
  step() { _runSteps(STEP); },
})`;

function start(page, { kind, sides, starts, level = 0 }) {
  const who = starts ?? sides.map(side => side === 'cpu' ? 'cpu' : 'player');
  const players = kind === 'attract' ? 0 : kind === 'playground' ? 3 : who.includes('cpu') ? 1 : 2;
  const game = page.run(PROBE);
  game.start(players, who, level);
  return { game, who, onePlayer: players === 1 && who.includes('player') };
}

// Notes everything the page's rules report, in order, by listening to its own calls.
function listen(game, events) {
  const after = (object, name, tell) => {
    const original = object[name];
    object[name] = function (...args) {
      const result = original.apply(this, args);
      tell(result, ...args);
      return result;
    };
  };
  const player = paddle => paddle.side < 0 ? 1 : 2;
  for (const paddle of game.paddles) after(paddle, 'step', ({ began, stepped, swung }) => {
    if (began) events.push({ type: 'twist', paddle: player(paddle) });
    if (stepped) events.push({ type: 'wind_up', paddle: player(paddle), step: stepped });
    if (swung) events.push({ type: 'swing', paddle: player(paddle) });
  });
  after(game.court, 'step', happened => {
    for (const { type, paddle, ...rest } of happened) {
      if (type === 'left') continue; // told by the Match
      const event = { type: type.replace(/[A-Z]/g, c => '_' + c.toLowerCase()), ...rest };
      if (paddle) event.paddle = player(paddle);
      events.push(event);
    }
  });
  if (game.match) after(game.match, 'ballLeft', ({ ace, earned }, past) => events.push({
    type: ace ? 'ace' : 'miss', player: past + 1, side: past ? 1 : -1, z: game.ball.z,
    'cyan.earned': earned[0], 'orange.earned': earned[1],
  }));
}

// What the page does without a call to listen to: seen by comparing before and after a step.
function noticed(game, before, onePlayer) {
  const events = game.arrivals.filter(([, at]) => before.introT < at && game.introT >= at).map(([type]) => ({ type }))
    .filter(({ type }) => type !== 'serves_in' || game.match); // the Playground has none, and stays silent
  if (before.phase !== 'rally' && game.phase === 'rally') events.push({ type: 'served', side: game.serveTo });
  if (before.phase === 'out' && game.phase === 'serve' && game.match.extraServe) events.push({ type: 'extra_serve' });
  if (!game.inPlay) {
    const event = { type: 'finished', winner: game.match.winner + 1 };
    COLOURS.forEach((colour, i) => { event[`${colour}.points`] = game.match.points[i]; });
    if (onePlayer) event.highscore = game.score;
    events.push(event);
  }
  return events;
}

// What an Adaptive CPU opponent knows: its skill, then each Shot's and each side's tries and Misses.
function learnt({ skill, book }) {
  const state = { 'cpu.skill': skill };
  for (const [what, [tries, misses]] of Object.entries({ ...book.shot, ...book.side })) {
    Object.assign(state, { [`cpu.${what}.tries`]: tries, [`cpu.${what}.misses`]: misses });
  }
  return state;
}

function stateOf(game) {
  const { ball, rally, match } = game;
  const state = {
    phase: game.phase, frozen: game.frozen, serve_to: game.serveTo, pattern: game.pattern,
    'ball.x': ball.x, 'ball.z': ball.z, 'ball.vx': ball.vx, 'ball.vz': ball.vz,
    'rally.steps': rally.steps, 'rally.length': rally.length, 'rally.smashed': rally.smashed, 'rally.blocked': rally.blocked,
  };
  if (match) state.serves_left = match.servesLeft;
  if (game.learner) Object.assign(state, learnt(game.learner));
  COLOURS.forEach((colour, i) => {
    const paddle = game.paddles[i], input = game.inputs[i];
    Object.assign(state, {
      [`${colour}.z`]: paddle.z, [`${colour}.vz`]: paddle.vz, [`${colour}.rot`]: paddle.rot(), [`${colour}.returns`]: rally.returns[i],
      [`in${i + 1}.dir`]: input.dir, [`in${i + 1}.fire`]: input.fire, [`in${i + 1}.aim`]: input.aim ?? 'none', [`in${i + 1}.hustle`]: input.hustle,
    });
    if (match) state[`${colour}.points`] = match.points[i];
    if (game.skills) state[`${colour}.skill`] = game.skills[i];
  });
  return state;
}

// Where the Ball and the Paddles would be if they only went on at their speed, as tests/recording.lua works it out.
function coast(state) {
  if (state.frozen) return state;
  const next = { ...state };
  if (state.phase === 'rally') for (const axis of ['x', 'z']) next[`ball.${axis}`] += state[`ball.v${axis}`] * DT;
  for (const colour of COLOURS) next[`${colour}.z`] += state[`${colour}.vz`] * DT;
  return next;
}

const fields = object => Object.entries(object).map(([name, value]) => ` ${name}=${value}`).join('');

// One step's line, or none if nothing changed but by coasting.
function lineOf(step, was, state, events, controls = []) {
  const guess = was ? coast(was) : {};
  const changed = Object.fromEntries(Object.entries(state).filter(([name, value]) => value !== guess[name]));
  const text = controls.map(name => ` >${name}`).join('') + fields(changed) + events.map(({ type, ...rest }) => ` !${type}${fields(rest)}`).join('');
  return text ? [step + text] : [];
}

function press(page, side, { dir, fire }) {
  const { up, down, fire: fireKey } = KEYS[side];
  page.key(up, dir < 0);
  page.key(down, dir > 0);
  page.key(fireKey, fire);
}

function record(folder, recipe, madeFrom) {
  const { skill: cpuSkill, book: cpuBook } = recipe.adaptive ?? {};
  const page = openPage(folder, recipe.seed, { cpuSkill, cpuBook });
  const { game, who, onePlayer } = start(page, recipe);
  const heard = [], counts = {};
  listen(game, heard);
  let state = stateOf(game), step = 0;
  const lines = lineOf(0, null, state, []);
  while (step < recipe.steps && game.inPlay) {
    recipe.sides.forEach((play, i) => {
      const view = { ball: game.ball, me: game.paddles[i], rally: game.rally, inRally: game.phase === 'rally' };
      if (play !== 'cpu') press(page, i, game.who[i] === 'player' ? play(view) : still);
    });
    const controls = (recipe.controls ?? []).filter(([at]) => at === step + 1).map(([, name]) => name);
    for (const name of controls) page.key(CONTROLS[name], true);
    const before = { phase: game.phase, introT: game.introT };
    heard.length = 0;
    game.step();
    step++;
    for (const name of controls) page.key(CONTROLS[name], false);
    const [arrived, after] = [[], []];
    for (const event of noticed(game, before, onePlayer)) (event.type.endsWith('_in') ? arrived : after).push(event);
    const events = [...arrived, ...heard, ...after], now = stateOf(game);
    lines.push(...lineOf(step, state, now, events, controls));
    for (const { type, kind, wound } of events) {
      const what = [type, kind, wound || null].filter(Boolean).join(' ');
      counts[what] = (counts[what] ?? 0) + 1;
    }
    state = now;
  }
  const setup = { kind: recipe.kind, cyan: who[0], orange: who[1], seed: recipe.seed, steps: step };
  if (recipe.level !== undefined) setup.level = recipe.level;
  return { text: [`# ${madeFrom}`, fields(setup).trim(), ...lines, ''].join('\n'), steps: step, counts };
}

module.exports = { record };
