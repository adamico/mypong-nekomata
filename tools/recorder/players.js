'use strict';

// Scripted players for the recordings. A player is called before each step with the Court as `view`, { ball, me, rally,
// inRally }, and returns what they press: { dir, fire }. What they do needn't be clever, only the same every time.

// The Court's measures and the timing of a Stroke that the players aim by, in the Omarchy version's units.
const FACE = 13.6, BALL_R = 0.4, HALF_H = 9.6, PADDLE_HALF = 2.1;
const LET_GO = 0.03, WIND_UP = [0, 0.04, 0.12, 0.2, 0.35];

// The Ball's z when it gets to `me`'s face, and how long that takes.
function arrival(ball, me) {
  const t = (me.side * (FACE - BALL_R) - ball.x) / ball.vx;
  const top = -HALF_H + BALL_R, span = 2 * -top;
  const u = (((ball.z + ball.vz * Math.max(t, 0) - top) % (2 * span)) + 2 * span) % (2 * span);
  return { t, z: top + (u > span ? 2 * span - u : u) };
}

const steer = (me, z, tight = 0.2) => Math.abs(z - me.z) <= tight ? 0 : Math.sign(z - me.z);
const still = { dir: 0, fire: false };

// A Stroke let go as the Ball arrives, after `wound` steps of wind-up, or 4 to hold it at the limit for a while. The Ball
// meets the half of the face nearer the Wall: a Smash, unless the player turns the other way and Blocks.
function stroke(wound, blocks) {
  return ({ ball, me }) => {
    const { t, z } = arrival(ball, me);
    if (me.stroke.twisting) return { dir: 0, fire: t > LET_GO };
    if (!me.stroke.upright) return still;
    const half = z > 0 ? 1 : -1, spot = z - half * PADDLE_HALF / 2;
    if (t <= LET_GO + WIND_UP[wound]) return { dir: blocks ? -half : half, fire: true };
    return { dir: steer(me, spot), fire: false };
  };
}

// The ways to play a Ball that comes.
const SHOTS = {
  plain: ({ ball, me }) => ({ dir: steer(me, arrival(ball, me).z), fire: false }),
  // Off one end of the face, moving through the Ball.
  english: ({ ball, me }) => {
    const { t, z } = arrival(ball, me), way = z > 0 ? -1 : 1;
    return { dir: t < 0.1 ? way : steer(me, z - way * 2.5), fire: false };
  },
  // On the last segment of the face, standing still.
  end: ({ ball, me }) => {
    const { z } = arrival(ball, me);
    return { dir: steer(me, z - (z > 0 ? 1 : -1) * 2.15, 0.15), fire: false };
  },
  smash1: stroke(1), smash2: stroke(2), smash3: stroke(3), held: stroke(4),
  block1: stroke(1, true), block2: stroke(2, true), block3: stroke(3, true),
  // Lets the Ball pass just beside the face, then drives the Paddle's end into it.
  side: ({ ball, me }) => {
    const { t, z } = arrival(ball, me), way = z > 0 ? 1 : -1;
    if (t < 0.03) return { dir: way, fire: false };
    return { dir: steer(me, z - way * (PADDLE_HALF + BALL_R + 0.3), 0.1), fire: false };
  },
  miss: ({ ball }) => ({ dir: ball.z > 0 ? -1 : 1, fire: false }),
};

// Plays these shots in turn, over and over: one each time the Ball comes. In between, waits in the middle.
function shots(...names) {
  let next = -1, coming = false;
  return view => {
    const comes = view.inRally && view.ball.vx * view.me.side > 0;
    if (comes && !coming) next = (next + 1) % names.length;
    coming = comes;
    return comes ? SHOTS[names[next]](view) : { dir: steer(view.me, 0), fire: false };
  };
}

// Two of these play Rallies of the lengths given, in turn: whoever the Ball comes to after that lets it past.
function rallies(...lengths) {
  let rally = -1, playing = false;
  return view => {
    if (view.inRally && !playing) rally++;
    playing = view.inRally;
    if (!view.inRally || view.ball.vx * view.me.side <= 0) return { dir: steer(view.me, 0), fire: false };
    return SHOTS[view.rally.length < lengths[rally % lengths.length] ? 'plain' : 'miss'](view);
  };
}

module.exports = { shots, rallies, still };
