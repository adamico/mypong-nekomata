-- A CPU opponent for one side. Each step it's shown the Court and returns an input like a
-- player's: the Session doesn't know who made it (ADR-0015). At the Adaptive CPU level it's also
-- told what became of each Ball, and learns from it.

local CpuCatch = require("src.cpu_catch")
local CpuLevels = require("src.cpu_levels")
local CpuPlan = require("src.cpu_plan")
local Measures = require("src.measures")
local Paddle = require("src.paddle")

local BALL_R, PADDLE_X = Measures.BALL_R, Measures.PADDLE_X

local SWING_LEAD = 0.03 -- how long before they meet a Smash lets go, in seconds
-- How far past the line along the Paddle's body its driven end touches a Ricochet's Ball.
local RICOCHET_TOUCH = math.sqrt((BALL_R + Measures.CAPSULE_R) ^ 2 - CpuPlan.RICOCHET_AT ^ 2)

---@class Cpu.View what it's shown; nothing in it is written
---@field balls Ball[]
---@field me Paddle
---@field opponent Paddle
---@field rally Rally
---@field in_rally boolean
---@field pickup? { z: number } the Pick-up waiting on the Net

---@class Cpu
---@field level? integer     a fixed one in src/cpu_levels.lua, or Adaptive.LEVEL
---@field adaptive? Adaptive  or the state it follows, at the Adaptive one
---@field private learns boolean   what happens to it feeds that state
---@field private touch? string    how the Ball coming at it last touched its Paddle: a Shot, or "block"
---@field plan? CpuPlan|CpuCatch for the Ball coming at it or held in its Catch, or the last one that was
---@field private coming boolean   the Ball is coming at it, or held
---@field private recovers? boolean it heads back to the middle until the Ball comes
---@field private random fun(): number
local Cpu = {}
Cpu.__index = Cpu

---@param options { level?: integer, adaptive?: Adaptive, learns?: boolean, random: fun(): number }
function Cpu.new(options)
  return setmetatable({
    level = options.level, adaptive = options.adaptive, learns = options.adaptive ~= nil and options.learns == true,
    random = options.random, coming = false,
  }, Cpu)
end

-- How well it plays now.
---@return CpuLevel
function Cpu:strength()
  return self.adaptive and self.adaptive:strength() or CpuLevels[self.level]
end

-- How each Shot is played, `t` seconds before the Ball reaches the face at `z`: returns the
-- direction, Fire, and the hustle if it isn't the plan's.
local PLAYS = {}

function PLAYS.plain(plan, view, _, z)
  if not view.me.stroke:is_upright() then return 0, false end
  return view.me:way_to(z - plan.rel, plan.tight), false
end

-- Drives through the Ball from DRIVE_T before they meet, so its English is at full speed.
function PLAYS.place(plan, view, t, z, dt)
  if not view.me.stroke:is_upright() then return 0, false end
  if plan.drive ~= 0 and t <= CpuPlan.DRIVE_T then return plan.drive, false, 1 end
  local run_up = plan.drive * Paddle.drive(CpuPlan.DRIVE_T, math.huge, dt)
  return view.me:way_to(z - plan.rel - run_up, plan.tight), false
end

-- Lets the Ball pass beside the face, then drives the Paddle's end into it, unless it's already past
-- the Paddle's centre, where the touch would send it back towards its own end.
function PLAYS.ricochet(plan, view, _, face_z, dt)
  local me, ball, way = view.me, plan.ball, plan.drive
  if not me.stroke:is_upright() or me.side * ball.x >= PADDLE_X then return 0, false end
  local t, z = plan:arrival_at_ricochet(ball, me.side)
  if not plan.struck then
    local _, drive_time = Paddle.drive(math.huge, way * (z - me.z) - (me:capsule_half() + RICOCHET_TOUCH), dt)
    plan.struck = t <= drive_time
  end
  if plan.struck then return way, false, 1 end
  return me:way_to(CpuPlan.ricochet_spot(me, way, z, face_z), math.min(plan.tight, 0.1)), false
end

-- Whether a Long Paddle can't line this half up with a Ball coming along a Wall: it was picked for a Ball read at the other
-- one. A usual Paddle then plays a Plain Return from a slightly different spot, which changes the next one. A Long one's
-- segments are so long that it's the same Return every time, and two Rookies never ended their Rally.
local function turns_wrong_half(me, half, z)
  return me.half_h > Measures.PADDLE_HALF_H and half * z < 0 and math.abs(z - half * me.half_h / 2) > me:max_z()
end

-- Lines the Ball up with its Backward half, Twists towards it as it nears, and lets go just before
-- they meet. Too late to wind up, it meets the Ball with a Plain Return.
function PLAYS.smash(plan, view, t, z)
  local me, half = view.me, plan.twist_to
  if me.stroke:is_twisting() then return 0, t > SWING_LEAD end
  if not me.stroke:is_upright() then return 0, false end
  if t <= SWING_LEAD then
    plan.shot, plan.rel = "plain", 0
    return 0, false
  end
  if turns_wrong_half(me, half, z) then
    half = -half
    plan.twist_to = half
  end
  local dir = me:way_to(z - half * me.half_h / 2, math.min(plan.tight, 0.4))
  local rel = z - me.z
  local lined_up = dir == 0 and rel * half > 0.15 and math.abs(rel) < me.half_h - 0.1
  if t <= CpuPlan.TWIST_LEAD and lined_up then return half, true end
  return dir, false
end

-- Counts the Shot it just played as it met the Ball, not as planned: a Block, or a Smash wound up too
-- late, is a Plain Return. With no touch, something else turned the Ball, such as an end Wall or a Shield.
local function count_shot(cpu, view)
  if not cpu.touch or not cpu.learns then return end
  local shot = cpu.touch
  if shot == "plain" and cpu.plan.shot == "place" then shot = "place" end
  if shot == "block" then shot = "plain" end
  cpu.adaptive:sent(cpu.plan.ball, shot, CpuPlan.side_reached(view.opponent, cpu.plan.ball))
end

-- Between Returns, it may head back to the middle.
local function wait_for_ball(cpu, view)
  if cpu.coming and view.in_rally then count_shot(cpu, view) end
  if cpu.coming or cpu.recovers == nil then cpu.recovers = cpu.random() < cpu:strength().recover end
  cpu.coming = false
  local heads_back = cpu.recovers and view.in_rally and view.me.stroke:is_upright()
  return heads_back and view.me:way_to(0, 0.6) or 0, false
end

-- The Ball coming at it that reaches its face first, if one is. Past the face, only the Ball it has planned for still
-- counts: when no other is coming, or while a Ricochet can still meet it.
local function coming_ball(cpu, view)
  if not view.in_rally then return nil end
  local side, planned = view.me.side, cpu.plan and cpu.plan.ball
  local first, soonest, past
  for _, ball in ipairs(view.balls) do
    if ball.vx * side > 0 then
      local t = CpuPlan.time_to_face(ball, side)
      local waits = ball == planned and cpu.plan.shot == "ricochet" and side * ball.x < PADDLE_X
      if t >= 0 or waits then
        if not first or t < soonest then first, soonest = ball, t end
      elseif ball == planned then
        past = ball
      end
    end
  end
  return first or past
end

-- The Ball held on its Paddle's face, if one is.
local function held_ball(view)
  for _, ball in ipairs(view.balls) do
    if ball:is_held_by(view.me) then return ball end
  end
end

-- Picks its Shot again for a Ball it has just caught, then plays it. With another Ball on its way it lets go in half the
-- time that one takes to arrive, to be there for it.
local function play_catch(cpu, view, ball, dt)
  if cpu.coming and cpu.plan.ball ~= ball then count_shot(cpu, view) end
  if cpu.plan == nil or cpu.plan.catch ~= ball.catch then
    local other = coming_ball(cpu, view)
    local time = other and CpuPlan.time_to_face(other, view.me.side) / 2
    cpu.coming, cpu.touch = true, nil
    cpu.plan = CpuCatch.new(ball, view, cpu:strength(), cpu.random, cpu.adaptive, time)
  end
  return cpu.plan:play(view, dt)
end

local function meet_ball(cpu, view, ball, dt)
  local turns_to_it = cpu.coming and cpu.plan.ball ~= ball
  if turns_to_it then count_shot(cpu, view) end
  if not cpu.coming or turns_to_it then
    cpu.coming, cpu.touch = true, nil
    cpu.plan = CpuPlan.new(ball, view, cpu:strength(), cpu.random, dt, cpu.adaptive)
  end
  local plan = cpu.plan
  if plan.react > 0 then
    plan.react = plan.react - dt
    return 0, false
  end
  if view.me.stroke:is_staggered() then return 0, false end
  local t, z = plan:arrival_at_face(plan.ball, view.me.side)
  return PLAYS[plan.shot](plan, view, t, z, dt)
end

-- One step of `dt`, shown the Court. Returns the input for its Paddle's step. Not to be asked in a
-- Smash's hitstop (ADR-0015).
---@param view Cpu.View
---@return Paddle.Input
function Cpu:think(view, dt)
  local held, ball = held_ball(view), coming_ball(self, view)
  local dir, fire, hustle
  if held then
    dir, fire = play_catch(self, view, held, dt)
  elseif ball then
    dir, fire, hustle = meet_ball(self, view, ball, dt)
  else
    dir, fire = wait_for_ball(self, view)
  end
  return { dir = dir, fire = fire, hustle = hustle or self.plan and self.plan.hustle or 1 }
end

-- Told of a Court event of its own Paddle: a `return`, or a `side_touch`, of which only the first counts. A touch of a
-- Ball it wasn't playing is no Shot of its.
function Cpu:touched(event)
  local touch
  if event.type == "return" then
    touch = event.kind
  elseif event.type == "side_touch" and event.first then
    touch = "ricochet"
  end
  if not touch then return end
  if self.plan and event.ball == self.plan.ball then
    self.touch = touch
  elseif self.learns then
    self.adaptive:forget(event.ball)
  end
end

-- Told that `ball` became two, `second` the other one.
function Cpu:split(ball, second)
  if self.learns then self.adaptive:split(ball, second) end
end

-- Told of a Lost Ball: `lost` if past its Paddle.
function Cpu:lost_ball(ball, lost)
  if self.learns then self.adaptive:lost_ball(ball, lost) end
end

-- Told that a Rally of a Match ended with `ball`: `lost` if past its Paddle, `ace` if by an Ace. One that learns
-- steps up or eases off. Returns the name of the CPU level it now plays nearest to, if that changed.
---@return string?
function Cpu:rally_over(ball, lost, ace)
  if not self.learns then return nil end
  local was = self:strength().name
  self.adaptive:rally_ended(ball, lost, ace)
  local now = self:strength().name
  return now ~= was and now or nil
end

return Cpu
