-- What the CPU opponent plans as the Ball turns towards it: how well it reads this Ball, and which
-- Shot it plays. src/cpu.lua then plays it.
--
-- The random numbers, and the arithmetic, keep the order of the Omarchy version's cpu.js (ADR-0023).

local JsMath = require("src.js_math")
local Measures = require("src.measures")
local Paddle = require("src.paddle")
local Rally = require("src.rally")

local clamp = JsMath.clamp
local HALF_H, BALL_R = Measures.HALF_H, Measures.BALL_R
local PADDLE_X = Measures.PADDLE_X
local FACE = PADDLE_X - Measures.PADDLE_W / 2

---@class CpuPlan
---@field ball Ball         the one it's for
---@field shot "plain"|"smash"|"place"|"ricochet"
---@field tight number     how close to its spot it settles
---@field hustle number    its share of the top speed moving there
---@field react number     seconds left before it moves
---@field foresees boolean it reads the Wall bounces ahead
---@field misread number   how far off its read is, early on
---@field rel number       where on the face it meets the Ball, from the Paddle's centre
---@field drive integer    the way it drives the Paddle into the Ball (a Placed shot's English, a Ricochet's end), 0 for none
---@field struck boolean   a Ricochet's drive has begun
---@field twist_to? integer which half of the face a Smash turns to the Ball
local CpuPlan = {}
CpuPlan.__index = CpuPlan

-- How long before they meet a Twist begins at the latest, and a Placed shot's drive begins, in seconds.
CpuPlan.TWIST_LEAD, CpuPlan.DRIVE_T = 0.24, 0.18
-- A Ricochet lets the Ball pass at least this far beside the face's end, then the end meets it this
-- far in front of the Paddle's centre.
CpuPlan.RICOCHET_GAP, CpuPlan.RICOCHET_AT = 0.5, 0.45

-- A z on the Court folded back between the Walls, as the Ball bounces.
local function fold_z(z)
  local top, span = -HALF_H + BALL_R, 2 * (HALF_H - BALL_R)
  local u = math.fmod(math.fmod(z - top, 2 * span) + 2 * span, 2 * span)
  return top + (u > span and 2 * span - u or u)
end

local function in_reach(me, z)
  return math.abs(z) <= me:max_z()
end

-- How long until the Ball's centre reaches `x`, and its z then, as this plan reads it.
function CpuPlan:arrival(ball, x)
  local t = (x - ball.x) / ball.vx
  local z = self.foresees and fold_z(ball.z + ball.vz * math.max(t, 0)) or ball.z
  return t, z + self.misread * clamp(t / 0.6, 0, 1)
end

-- The same for the face of the Paddle at `side`.
function CpuPlan:arrival_at_face(ball, side)
  return self:arrival(ball, side * (FACE - BALL_R))
end

-- The same for where a Ricochet meets the Ball.
function CpuPlan:arrival_at_ricochet(ball, side)
  return self:arrival(ball, side * (PADDLE_X - CpuPlan.RICOCHET_AT))
end

-- How long until the Ball reaches the face of the Paddle at `side`: below 0 once it's past.
function CpuPlan.time_to_face(ball, side)
  return (side * (FACE - BALL_R) - ball.x) / ball.vx
end

-- Where a Ricochet off the end of `me` at `way` waits for a Ball that passes the face at `face_z` and is met at `z`.
function CpuPlan.ricochet_spot(me, way, z, face_z)
  local line = way > 0 and math.min(z, face_z) or math.max(z, face_z)
  return line - way * (me.half_h + BALL_R + CpuPlan.RICOCHET_GAP)
end

-- Which side of the opponent's Paddle the Ball reaches its face on: -1 above it, 1 below.
function CpuPlan.side_reached(opponent, ball)
  local flight = 2 * (FACE - BALL_R) / math.abs(ball.vx)
  local side = JsMath.sign(fold_z(ball.z + ball.vz * flight) - opponent.z)
  return side ~= 0 and side or 1
end

-- What the planning of one Ball works on.
---@class CpuApproach
---@field ball Ball
---@field view Cpu.View
---@field level CpuLevel
---@field adaptive? Adaptive what it has learnt, at the Adaptive CPU level
---@field random fun(): number
---@field dt number
---@field face_z number    where the Ball reaches the face, as read
---@field time_left number to move before then, in seconds

-- Every segment, with the Paddle still or driving up or down through the Ball, that it has the time
-- to reach. Each is scored by how far it would send the Ball from the opponent, for the time they
-- have, towards the side an Adaptive one has seen them Miss on more, and a little less for the
-- face's end segments, the easiest to miss with.
local function placed_shots(approach)
  local view, me, face_z, adaptive = approach.view, approach.view.me, approach.face_z, approach.adaptive
  local speed, options = view.rally.speed, {}
  local flight, drive = 2 * (FACE - BALL_R) / speed, Paddle.drive(CpuPlan.DRIVE_T, math.huge, approach.dt)
  local half = me.half_h + BALL_R
  for segment = 1, 8 do
    for way = -1, 1 do
      local rel = (segment - 0.5) / 8 * 2 * half - half
      local contact = face_z - rel
      local spot = contact - way * drive
      local time = math.abs(spot - me.z) / Paddle.SPEED + (way ~= 0 and CpuPlan.DRIVE_T or 0)
      if in_reach(me, contact) and in_reach(me, spot) and not (time > approach.time_left - 0.05) then
        local vz = Rally.return_vz(speed, Rally.english_on_face(segment, way * Paddle.SPEED), 0)
        local away = fold_z(face_z + vz * flight) - view.opponent.z
        local run = math.max(0, math.abs(away) - view.opponent.half_h * 0.8)
        local edge = (segment == 1 or segment == 8) and 0.1 or 0
        local lean = adaptive and adaptive:side_lean(away < 0 and -1 or 1) or 0
        table.insert(options, {
          rel = rel, drive = way, score = run / (Paddle.SPEED * flight) + lean - edge, order = #options,
        })
      end
    end
  end
  return options
end

local function better(a, b)
  if a.score ~= b.score then return a.score > b.score end
  return a.order < b.order -- JavaScript's sort keeps equals in order, and Lua's doesn't
end

-- What each picked Shot adds to the plan. One it can't play leaves the Plain Return.
local PLANS = {}

function PLANS.plain() end

function PLANS.smash(plan, approach)
  local me, halves = approach.view.me, {}
  for _, half in ipairs({ -1, 1 }) do
    if in_reach(me, approach.face_z - half * me.half_h / 2) then table.insert(halves, half) end
  end
  if #halves == 0 or approach.time_left <= CpuPlan.TWIST_LEAD then return end
  plan.shot, plan.twist_to = "smash", halves[math.floor(approach.random() * #halves) + 1]
end

-- The best of its options, or one of the better half.
function PLANS.place(plan, approach)
  local options = placed_shots(approach)
  if #options == 0 then return end
  table.sort(options, better)
  local pick = 1
  if approach.random() >= approach.level.aim then
    pick = math.floor(approach.random() * math.ceil(#options / 2)) + 1
  end
  plan.shot, plan.rel, plan.drive = "place", options[pick].rel, options[pick].drive
end

-- Only from the side the Ball slides towards: one sliding away from the Paddle's end outruns its drive.
function PLANS.ricochet(plan, approach)
  local me, face_z, ends = approach.view.me, approach.face_z, {}
  local _, z = plan:arrival_at_ricochet(approach.ball, me.side)
  local slide = z - face_z
  for _, way in ipairs({ -1, 1 }) do
    local spot = CpuPlan.ricochet_spot(me, way, z, face_z)
    if way * slide < 0.05 and in_reach(me, spot) and math.abs(spot - me.z) / Paddle.SPEED < approach.time_left - 0.1 then
      table.insert(ends, way)
    end
  end
  if #ends == 0 then return end
  plan.shot, plan.drive = "ricochet", ends[math.floor(approach.random() * #ends) + 1]
end

local MOST = 0.95 -- the chances together: even a Ball that would Stagger it isn't always Smashed

-- Each Shot's chance against this Ball, in the order they're picked from. An Adaptive one leans
-- them by what it has learnt.
local function chances_of(rally, ball, level, adaptive)
  local chances = {}
  if rally:staggers(ball) then
    chances = { { "smash", level.counter } }
  else
    for i, shot in ipairs({ "smash", "place", "ricochet" }) do
      chances[i] = { shot, level[shot] * (adaptive and adaptive:shot_lean(shot) or 1) }
    end
  end
  local total = 0
  for _, chance in ipairs(chances) do total = total + chance[2] end
  if total > MOST then
    for _, chance in ipairs(chances) do chance[2] = chance[2] * (MOST / total) end
  end
  return chances
end

local function pick_shot(chances, roll)
  for _, chance in ipairs(chances) do
    if roll < chance[2] then return chance[1] end
    roll = roll - chance[2]
  end
  return "plain"
end

-- A plan for `ball`, now coming at `view.me`, at `level`, leaning as an `adaptive` one has learnt.
---@param ball Ball
---@param view Cpu.View
---@param level CpuLevel
---@param random fun(): number
---@param adaptive? Adaptive
function CpuPlan.new(ball, view, level, random, dt, adaptive)
  local plan = setmetatable({
    ball = ball, shot = "plain", tight = level.tight, hustle = level.hustle, react = level.react, rel = 0, drive = 0,
    struck = false,
  }, CpuPlan)
  plan.foresees = random() < level.foresee
  plan.misread = (random() * 2 - 1) * level.misread
  local t, face_z = plan:arrival_at_face(ball, view.me.side)
  local shot = pick_shot(chances_of(view.rally, ball, level, adaptive), random())
  PLANS[shot](plan, {
    ball = ball, view = view, level = level, adaptive = adaptive, random = random, dt = dt, face_z = face_z,
    time_left = t - level.react,
  })
  return plan
end

return CpuPlan
