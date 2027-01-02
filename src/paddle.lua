-- A Paddle at its end of the Court: how long it is, how it moves, how it's turned, and where a point of the
-- Court is on it.

local JsMath = require("src.js_math")
local Measures = require("src.measures")
local Stroke = require("src.stroke")

local clamp, sign = JsMath.clamp, JsMath.sign
local PADDLE_X = Measures.PADDLE_X

---@class Paddle.Input
---@field dir integer    where its player points: -1 up, 0 or 1 down
---@field fire boolean   Fire held or not
---@field aim? number    a mouse player's spot, gone to at once (ADR-0014)
---@field hustle? number the share of the top speed on the keys, 1 when absent

---@class Paddle
---@field side integer    -1 (left, cyan) or 1 (right, orange)
---@field player integer  1 (cyan) or 2 (orange)
---@field stroke Stroke
---@field half_h number   half its length: change it with `resize`
---@field z number        its centre, along its end of the Court
---@field vz number
---@field prev_z number   where it was at the start of the last step: the drawing blends from here
---@field prev_rot number how it was turned then: the face test sweeps from here
local Paddle = {}
Paddle.__index = Paddle

Paddle.SPEED = 15
Paddle.ACCEL = 190
Paddle.STAGGER_T = 0.5

local TWIST_SLOPE = { 0, 0.12, 0.25, 0.36 }

function Paddle.new(side)
  return setmetatable({
    side = side, player = side < 0 and 1 or 2, stroke = Stroke.new(), half_h = Measures.PADDLE_HALF_H,
    z = 0, vz = 0, prev_z = 0, prev_rot = 0,
  }, Paddle)
end

-- Makes the Paddle `half_h` long either side of its centre. Beside a Wall it moves in at once, to stay inside the Court.
---@param half_h number
function Paddle:resize(half_h)
  self.half_h = half_h
  self.z, self.prev_z = self:within_reach(self.z), self:within_reach(self.prev_z)
end

-- How far from the middle its centre can go, up or down the Court.
function Paddle:max_z()
  return Measures.HALF_H - self.half_h
end

-- The nearest its centre can go to `z`.
function Paddle:within_reach(z)
  return clamp(z, -self:max_z(), self:max_z())
end

-- Up or down towards `z`, or still once within `tight` of it, as a player on the keys would press.
---@return integer
function Paddle:way_to(z, tight)
  local off = self:within_reach(z) - self.z
  return math.abs(off) > tight and sign(off) or 0
end

-- Its body is a capsule: how long the line along it is, either side of its centre.
function Paddle:capsule_half()
  return self.half_h - Measures.CAPSULE_R
end

-- A Paddle's speed one step on, pushed `dir` on the keys, capped at `top`.
local function accelerate(vz, dir, top, dt)
  return clamp(vz + dir * Paddle.ACCEL * dt, -top, top)
end

-- The face's slope at a continuous Twist amount (0 to 3 steps), between TWIST_SLOPE's steps. Past
-- 3 steps, only in a big overshoot, it carries on at the last steps' rate.
local function slope(amount)
  local a = clamp(amount, 0, 5)
  if a > 3 then return TWIST_SLOPE[4] + (a - 3) * (TWIST_SLOPE[4] - TWIST_SLOPE[3]) end
  local i = math.min(2, math.floor(a))
  return TWIST_SLOPE[i + 1] + (TWIST_SLOPE[i + 2] - TWIST_SLOPE[i + 1]) * (a - i)
end

-- How far a Paddle turns (radians) for a signed Twist amount in steps, before its side and face
-- set the way.
function Paddle.twist_angle(amount)
  return sign(amount) * math.atan(slope(math.abs(amount))) * 1.6
end

-- Its turn on the Court now, in radians: the collisions, the face test and the drawing all use
-- this, so they match.
function Paddle:rot()
  local amount = self.stroke:amount()
  if amount == 0 then return 0 end
  return self:turn_way() * Paddle.twist_angle(amount)
end

-- Which way a Twist turns it on the Court: its face's side, mirrored at the left end.
function Paddle:turn_way()
  return self.side < 0 and -self.stroke.face or self.stroke.face
end

-- A Court point in the Paddle's own frame (x across it, z along it), with the Paddle at `at_z`
-- turned `at_rot`: where it is now unless given.
function Paddle:to_local(x, z, at_z, at_rot)
  local rot = at_rot or self:rot()
  local dx, dz = x - self.side * PADDLE_X, z - (at_z or self.z)
  local c, s = math.cos(rot), math.sin(rot)
  return dx * c - dz * s, dx * s + dz * c
end

-- A point in the Paddle's own frame, as it is now, back on the Court.
function Paddle:from_local(lx, lz)
  local rot = self:rot()
  local c, s = math.cos(rot), math.sin(rot)
  return self.side * PADDLE_X + lx * c + lz * s, self.z - lx * s + lz * c
end

-- One step of `dt` with the input given. The Stroke steps first; the Paddle moves only if it was
-- and still is upright. Returns the Stroke's outcome.
---@param input Paddle.Input
function Paddle:step(input, dt)
  self:hold()
  local was_upright = self.stroke:is_upright()
  local outcome = self.stroke:step(input.fire, input.dir, dt)
  if not was_upright or not self.stroke:is_upright() then
    self.vz = 0
    return outcome
  end
  if input.aim then
    self.vz = (input.aim - self.z) / dt
    self.z = input.aim
    return outcome
  end
  local dir = input.dir
  if dir == 0 or sign(self.vz) ~= dir then self.vz = 0 end
  if dir ~= 0 then self.vz = accelerate(self.vz, dir, Paddle.SPEED * (input.hustle or 1), dt) end
  local wanted = self.z + self.vz * dt
  self.z = self:within_reach(wanted)
  if self.z ~= wanted then self.vz = 0 end
  return outcome
end

-- Keeps where it is now as where it was, for a step it is not stepped (hitstop, the Opening).
function Paddle:hold()
  self.prev_z, self.prev_rot = self.z, self:rot()
end

-- Locks the Paddle upright and still for STAGGER_T seconds, whatever its Stroke was doing.
function Paddle:stagger()
  self.stroke:stagger(Paddle.STAGGER_T)
  self.vz = 0
end

-- Where it is, stopped, upright with no Stroke left over and waiting for a fresh press of Fire: a
-- Playground side changing hands.
function Paddle:release()
  self.vz = 0
  self.stroke:reset()
  self:hold()
end

-- A Paddle driven flat out from a standstill, in steps of `dt`, moved as `step` moves one on the
-- keys: how far it gets in `t` seconds or until it has covered `d`, and how long that takes. It's
-- how the CPU opponent plans what it can reach.
function Paddle.drive(t, d, dt)
  local z, v, time = 0, 0, 0
  while time < t - 1e-9 and z < d do
    v = accelerate(v, 1, Paddle.SPEED, dt)
    z = z + v * dt
    time = time + dt
  end
  return z, time
end

return Paddle
