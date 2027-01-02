-- A CPU opponent for one side. Each step it's shown the Court and returns an input like a
-- player's: the Session doesn't know who made it (ADR-0015). At the Adaptive CPU level it's also
-- told what became of each Ball, and learns from it.

local CpuLevels = require("src.cpu_levels")
local CpuPlan = require("src.cpu_plan")
local JsMath = require("src.js_math")
local Measures = require("src.measures")
local Paddle = require("src.paddle")

local clamp, sign = JsMath.clamp, JsMath.sign
local BALL_R, PADDLE_X, PADDLE_W = Measures.BALL_R, Measures.PADDLE_X, Measures.PADDLE_W
local PADDLE_HALF_H, PADDLE_MAX_Z = Measures.PADDLE_HALF_H, Measures.PADDLE_MAX_Z

local SWING_LEAD = 0.03 -- how long before they meet a Smash lets go, in seconds
-- How far from the Paddle's centre its driven end touches a Ricochet's Ball.
local RICOCHET_TOUCH = PADDLE_HALF_H - PADDLE_W / 2
  + math.sqrt((BALL_R + PADDLE_W / 2) ^ 2 - CpuPlan.RICOCHET_AT ^ 2)

---@class Cpu.View what it's shown; nothing in it is written
---@field balls Ball[]
---@field me Paddle
---@field opponent Paddle
---@field rally Rally
---@field in_rally boolean

---@class Cpu
---@field level? integer     in src/cpu_levels.lua, at a fixed CPU level
---@field adaptive? Adaptive  or the state it follows, at the Adaptive one
---@field private learns boolean   what happens to it feeds that state
---@field private touch? string    how the Ball coming at it last touched its Paddle: a Shot, or "block"
---@field plan? CpuPlan      for the Ball coming at it, or the last one that did
---@field private coming boolean   the Ball is coming at it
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

-- Up or down for the Paddle towards a spot, or still once within `tight` of it.
local function steer(me, z, tight)
  local off = clamp(z, -PADDLE_MAX_Z, PADDLE_MAX_Z) - me.z
  return math.abs(off) > tight and sign(off) or 0
end

-- How each Shot is played, `t` seconds before the Ball reaches the face at `z`: returns the
-- direction, Fire, and the hustle if it isn't the plan's.
local PLAYS = {}

function PLAYS.plain(plan, view, _, z)
  if not view.me.stroke:is_upright() then return 0, false end
  return steer(view.me, z - plan.rel, plan.tight), false
end

-- Drives through the Ball from DRIVE_T before they meet, so its English is at full speed.
function PLAYS.place(plan, view, t, z, dt)
  if not view.me.stroke:is_upright() then return 0, false end
  if plan.drive ~= 0 and t <= CpuPlan.DRIVE_T then return plan.drive, false, 1 end
  local run_up = plan.drive * Paddle.drive(CpuPlan.DRIVE_T, math.huge, dt)
  return steer(view.me, z - plan.rel - run_up, plan.tight), false
end

-- Lets the Ball pass beside the face, then drives the Paddle's end into it, unless it's already past
-- the Paddle's centre, where the touch would send it back towards its own end.
function PLAYS.ricochet(plan, view, _, face_z, dt)
  local me, ball, way = view.me, plan.ball, plan.drive
  if not me.stroke:is_upright() or me.side * ball.x >= PADDLE_X then return 0, false end
  local t, z = plan:arrival_at_ricochet(ball, me.side)
  if not plan.struck then
    local _, drive_time = Paddle.drive(math.huge, way * (z - me.z) - RICOCHET_TOUCH, dt)
    plan.struck = t <= drive_time
  end
  if plan.struck then return way, false, 1 end
  return steer(me, CpuPlan.ricochet_spot(way, z, face_z), math.min(plan.tight, 0.1)), false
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
  local dir = steer(me, z - half * PADDLE_HALF_H / 2, math.min(plan.tight, 0.4))
  local rel = z - me.z
  local lined_up = dir == 0 and rel * half > 0.15 and math.abs(rel) < PADDLE_HALF_H - 0.1
  if t <= CpuPlan.TWIST_LEAD and lined_up then return half, true end
  return dir, false
end

-- Counts the Shot it just played as it met the Ball, not as planned: a Block, or a Smash wound up too
-- late, is a Plain Return. With no touch, something else turned the Ball, such as an end Wall.
local function count_shot(cpu, view)
  if not cpu.touch or not cpu.learns then return end
  local shot = cpu.touch
  if shot == "plain" and cpu.plan.shot == "place" then shot = "place" end
  if shot == "block" then shot = "plain" end
  cpu.adaptive:sent(shot, CpuPlan.side_reached(view.opponent, cpu.plan.ball))
end

-- Between Returns, it may head back to the middle.
local function wait_for_ball(cpu, view)
  if cpu.coming and view.in_rally then count_shot(cpu, view) end
  if cpu.coming or cpu.recovers == nil then cpu.recovers = cpu.random() < cpu:strength().recover end
  cpu.coming = false
  local heads_back = cpu.recovers and view.in_rally and view.me.stroke:is_upright()
  return heads_back and steer(view.me, 0, 0.6) or 0, false
end

-- The Ball coming at it, if one is.
local function coming_ball(view)
  if not view.in_rally then return nil end
  for _, ball in ipairs(view.balls) do
    if ball.vx * view.me.side > 0 then return ball end
  end
end

local function meet_ball(cpu, view, ball, dt)
  if not cpu.coming then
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
  local ball = coming_ball(view)
  local dir, fire, hustle
  if ball then dir, fire, hustle = meet_ball(self, view, ball, dt) else dir, fire = wait_for_ball(self, view) end
  return { dir = dir, fire = fire, hustle = hustle or self.plan and self.plan.hustle or 1 }
end

-- Told of a Court event of its own Paddle: a `return`, or a `side_touch`, of which only the first counts.
function Cpu:touched(event)
  if event.type == "return" then
    self.touch = event.kind
  elseif event.type == "side_touch" and event.first then
    self.touch = "ricochet"
  end
end

-- Told that a Rally of a Match ended: `lost` if past its Paddle, `ace` if by an Ace. One that learns
-- steps up or eases off. Returns the name of the CPU level it now plays nearest to, if that changed.
---@return string?
function Cpu:rally_over(lost, ace)
  if not self.learns then return nil end
  local was = self:strength().name
  self.adaptive:rally_ended(lost, ace)
  local now = self:strength().name
  return now ~= was and now or nil
end

return Cpu
