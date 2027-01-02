-- How the CPU opponent aims: what sending the Ball some way from its Paddle's face is worth, and how often it finds the
-- best of the Shots it could play.

local JsMath = require("src.js_math")
local Measures = require("src.measures")
local Paddle = require("src.paddle")
local Pickups = require("src.pickups")

local HALF_H, BALL_R = Measures.HALF_H, Measures.BALL_R
local FACE = Measures.PADDLE_X - Measures.PADDLE_W / 2

local CpuAim = {}

-- What a Placed shot through the waiting Pick-up is worth, where 1 is sending the Ball as far from the opponent as
-- their Paddle goes in the time they have.
CpuAim.PICKUP_WORTH = 0.3

-- A z on the Court folded back between the Walls, as the Ball bounces.
function CpuAim.fold_z(z)
  local top, span = -HALF_H + BALL_R, 2 * (HALF_H - BALL_R)
  local u = math.fmod(math.fmod(z - top, 2 * span) + 2 * span, 2 * span)
  return top + (u > span and 2 * span - u or u)
end

-- Seconds from one face to the other for a Ball at this speed across the Court.
function CpuAim.flight(speed)
  return 2 * (FACE - BALL_R) / speed
end

-- What a Ball that leaves the face at `z`, at `speed` across the Court and `vz` along it, is worth: how far it passes
-- from the opponent, for the time they have, and more towards the side an Adaptive one has seen them Miss on more.
---@param view Cpu.View
---@param adaptive? Adaptive
function CpuAim.worth(view, z, speed, vz, adaptive)
  local flight = CpuAim.flight(speed)
  local away = CpuAim.fold_z(z + vz * flight) - view.opponent.z
  local run = math.max(0, math.abs(away) - view.opponent.half_h * 0.8)
  local lean = adaptive and adaptive:side_lean(away < 0 and -1 or 1) or 0
  return run / (Paddle.SPEED * flight) + lean
end

-- Whether a Ball flying from `x`, `z` meets `pickup` on the Net, off the Walls too.
---@param pickup { z: number }
function CpuAim.goes_through(pickup, x, z, vx, vz)
  local t = -x / vx
  if t < 0 then return false end
  local off = math.abs(CpuAim.fold_z(z + vz * t) - pickup.z)
  return off * math.abs(vx) / JsMath.hypot(vx, vz) <= Pickups.R + BALL_R
end

-- What the waiting Pick-up adds to a Placed shot that leaves `side`'s face at `z`: nothing unless it goes through it.
---@param pickup? { z: number }
function CpuAim.pickup_worth(pickup, side, z, speed, vz)
  if not pickup then return 0 end
  return CpuAim.goes_through(pickup, side * (FACE - BALL_R), z, -side * speed, vz) and CpuAim.PICKUP_WORTH or 0
end

local function better(a, b)
  if a.score ~= b.score then return a.score > b.score end
  return a.order < b.order -- JavaScript's sort keeps equals in order, and Lua's doesn't
end

-- The best of some options, each with its `score` and its `order` in the list, as often as `aim` says; else any of the
-- better half.
---@generic Option
---@param options Option[]
---@param aim number
---@param random fun(): number
---@return Option
function CpuAim.choose(options, aim, random)
  table.sort(options, better)
  local pick = 1
  if random() >= aim then pick = math.floor(random() * math.ceil(#options / 2)) + 1 end
  return options[pick]
end

return CpuAim
