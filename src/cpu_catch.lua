-- What the CPU opponent does with a Catch: it picks its Shot again, a Placed shot or a Smash, carries the Ball to where
-- it lets go from, and lets go well within a second. It stands in for the CpuPlan of the Ball it caught.
--
-- It lets go of a Placed shot by a tap of Fire with no direction, so its Paddle stands still and adds no English: the
-- segment the Ball touched says how steeply it goes, and only the place is its to choose. A Smash also has its wind-up.

local CpuAim = require("src.cpu_aim")
local JsMath = require("src.js_math")
local Measures = require("src.measures")
local Paddle = require("src.paddle")
local Rally = require("src.rally")
local Stroke = require("src.stroke")

local clamp = JsMath.clamp
local HIGHEST = Measures.HALF_H - Measures.BALL_R -- how far up or down the Court a Ball's centre can be

local LONGEST = 0.9 -- seconds it holds a Ball at most
local SPACING = 1 -- between the places it thinks of letting go from
local SLACK = 0.1 -- seconds more than a move takes at full speed, to start and to settle

---@class CpuCatch
---@field ball Ball
---@field catch Catch
---@field shot "plain"|"place"|"smash" what it has let go with: "plain" until it does
---@field hustle number
---@field private tight number
---@field private react number seconds left before it moves
---@field private left number  seconds left before it lets go wherever it is
---@field private z number     where its Paddle lets go from
---@field private wind integer how far it winds up first: 0 for a Placed shot
---@field private half integer the way a Twist turns the Ball's half backward
local CpuCatch = {}
CpuCatch.__index = CpuCatch

---@class CpuCatch.Option a way to let go
---@field z number
---@field wind integer
---@field score number
---@field order integer

-- Every place along its end that it has the time to let go from, where it is now first.
local function places(me, hustle, time)
  local all, count = { me.z }, math.floor(me:max_z() / SPACING)
  for i = -count, count do
    local z = i * SPACING
    if math.abs(z - me.z) / (Paddle.SPEED * hustle) + SLACK <= time then table.insert(all, z) end
  end
  return all
end

-- How long a Twist takes to wind up this far.
local function wind_time(wind)
  return (wind - 1) * Stroke.TWIST_STEP_T
end

-- The Placed shots it has the `time` for, each worth what it would be from a face, and more through the Pick-up.
---@return CpuCatch.Option[]
local function placed_shots(view, along, hustle, time, adaptive)
  local me, speed, options = view.me, view.rally.speed, {}
  for _, z in ipairs(places(me, hustle, time)) do
    local ball_z = clamp(z + along, -HIGHEST, HIGHEST)
    local segment = Rally.segment_at((ball_z - z) / (me.half_h + Measures.BALL_R))
    local vz = Rally.return_vz(speed, Rally.english_on_face(segment, 0), 0)
    table.insert(options, {
      z = z, wind = 0, order = #options,
      score = CpuAim.worth(view, ball_z, speed, vz, adaptive) + CpuAim.pickup_worth(view.pickup, me.side, ball_z, speed, vz),
    })
  end
  return options
end

-- The Smashes it has the `time` for. The Ball leaves square to the face, towards the half it's on.
---@return CpuCatch.Option[]
local function smashes(view, along, half, hustle, time, adaptive)
  local options = {}
  for wind = 1, Stroke.MAX_WIND do
    local speed = view.rally:smash_speed(wind)
    local vz = Rally.return_vz(speed, 0, half * Paddle.twist_angle(wind))
    if wind_time(wind) <= time then
      for _, z in ipairs(places(view.me, hustle, time - wind_time(wind))) do
        local worth = CpuAim.worth(view, clamp(z + along, -HIGHEST, HIGHEST), speed, vz, adaptive)
        table.insert(options, { z = z, wind = wind, score = worth, order = #options })
      end
    end
  end
  return options
end

-- The chance that it's a Placed shot and not a Smash: as it plays them off a Ball in flight.
local function place_chance(level, adaptive)
  local place = level.place * (adaptive and adaptive:shot_lean("place") or 1)
  local smash = level.smash * (adaptive and adaptive:shot_lean("smash") or 1)
  return place / (place + smash)
end

-- A plan for `ball`, just caught by `view.me`, to let go of within `time` seconds if that's less than it would take. One
-- caught in a Twist is let go of at once, as that was for a Smash.
---@param ball Ball
---@param view Cpu.View
---@param level CpuLevel
---@param random fun(): number
---@param adaptive? Adaptive
---@param time? number
function CpuCatch.new(ball, view, level, random, adaptive, time)
  local me, left = view.me, math.min(time or LONGEST, LONGEST)
  local _, _, along = ball.catch:place()
  local plan = setmetatable({
    ball = ball, catch = ball.catch, shot = "plain", hustle = level.hustle, tight = level.tight, react = level.react,
    left = left, z = me.z, wind = 0, half = along < 0 and -1 or 1,
  }, CpuCatch)
  if me.stroke:is_twisting() then
    plan.react = 0
    return plan
  end
  local placed = random() < place_chance(level, adaptive)
  local to_move = left - level.react
  local options = placed and placed_shots(view, along, level.hustle, to_move, adaptive)
    or smashes(view, along, plan.half, level.hustle, to_move, adaptive)
  if #options > 0 then
    local option = CpuAim.choose(options, level.aim, random)
    plan.z, plan.wind = option.z, option.wind
  end
  return plan
end

-- One step of `dt`. Returns the direction and Fire.
---@param view Cpu.View
---@return integer dir, boolean fire
function CpuCatch:play(view, dt)
  local me = view.me
  self.left, self.react = self.left - dt, self.react - dt
  local in_time = self.left > 0
  if me.stroke:is_twisting() then return 0, in_time and me.stroke:amount() < self.wind end
  if in_time then
    if self.react > 0 or not me.stroke:is_upright() then return 0, false end
    local dir = me:way_to(self.z, self.tight)
    if dir ~= 0 then return dir, false end
    if self.wind > 0 then return self.half, true end
    self.shot = "place"
  end
  return 0, true
end

return CpuCatch
