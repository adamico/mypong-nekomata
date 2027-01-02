-- A Paddle's Stroke: a Twist while Fire is held, and the Swing when it is let go. A Stagger cuts
-- it short and blocks the next one.

---@class Stroke
---@field face integer  the side the face is turned to in the last Twist: -1 or 1, 0 before the first
---@field wound integer the wind-up the current Swing was let go from, in steps
---@field private phase "upright"|"twist"|"swing"|"settle"|"stagger"
---@field private wind integer      how far the Twist is wound up, in steps
---@field private left number       seconds to the Twist's next step, or to the Stagger's end
---@field private swing_amount number the Twist left in a Swing, in steps, below 0 past upright
---@field private pending boolean   a fresh press of Fire waits for a direction
---@field private fire_was boolean  Fire in the last step
local Stroke = {}
Stroke.__index = Stroke

Stroke.TWIST_STEP_T = 0.08
Stroke.SWING_STEP_T = 0.04
Stroke.MAX_WIND = 3

-- How far past upright a Swing goes, in steps, for each wind-up.
local OVERSHOOT = { 0.6, 2, 4.5 }

function Stroke.new()
  local stroke = setmetatable({ face = 0 }, Stroke)
  stroke:reset()
  return stroke
end

function Stroke:is_upright()
  return self.phase == "upright"
end

function Stroke:is_twisting()
  return self.phase == "twist"
end

function Stroke:is_staggered()
  return self.phase == "stagger"
end

-- In a Swing's forward swing, where it Smashes or Blocks (ADR-0012).
function Stroke:is_swinging()
  return self.phase == "swing"
end

-- In a Twist or a Swing's forward swing: its Backward half is the one that Smashes.
function Stroke:is_turned()
  return self.phase == "twist" or self.phase == "swing"
end

-- The Twist now in steps: positive turned towards the face.
function Stroke:amount()
  if self.phase == "twist" then return self.wind end
  if self.phase == "swing" or self.phase == "settle" then return self.swing_amount end
  return 0
end

-- The Swing's pace in steps a second, growing with the wind-up: every Swing then takes as long to
-- reach upright, so a big wind-up must be let go as late as a flick and can't be prepared early.
local function swing_rate(stroke)
  return stroke.wound / Stroke.SWING_STEP_T
end

local function come_upright(stroke)
  stroke.phase, stroke.pending = "upright", false
end

-- What a step does in each phase, filling in its outcome.
local PHASES = {}

-- A Twist begins on a press of Fire with a direction, or on pointing one while a fresh press is
-- still held.
function PHASES.upright(stroke, fire, dir, _, new_press, outcome)
  if new_press then stroke.pending = true end
  if not fire then stroke.pending = false end
  if stroke.pending and dir ~= 0 then
    stroke.phase, stroke.pending = "twist", false
    stroke.face, stroke.wind, stroke.left = dir, 1, Stroke.TWIST_STEP_T
    outcome.began = true
  end
end

function PHASES.twist(stroke, fire, _, dt, _, outcome)
  if not fire then
    stroke.phase, stroke.wound, stroke.swing_amount = "swing", stroke.wind, stroke.wind
    outcome.swung = true
    return
  end
  stroke.left = stroke.left - dt
  if stroke.left <= 0 and stroke.wind < Stroke.MAX_WIND then
    stroke.wind, stroke.left = stroke.wind + 1, Stroke.TWIST_STEP_T
    outcome.stepped = stroke.wind
  end
end

function PHASES.swing(stroke, _, _, dt)
  stroke.swing_amount = stroke.swing_amount - dt * swing_rate(stroke)
  local peak = -OVERSHOOT[stroke.wound]
  if stroke.swing_amount <= peak then stroke.phase, stroke.swing_amount = "settle", peak end
end

function PHASES.settle(stroke, _, _, dt)
  stroke.swing_amount = stroke.swing_amount + dt * swing_rate(stroke) / 2
  if stroke.swing_amount >= 0 then come_upright(stroke) end
end

function PHASES.stagger(stroke, _, _, dt)
  stroke.left = stroke.left - dt
  if stroke.left <= 0 then come_upright(stroke) end
end

-- One step of `dt` with Fire held or not and the direction pressed (-1, 0 or 1). Returns what
-- happened: whether a Twist `began`, the step it `stepped` up to (0 for none), whether a
-- Swing began (`swung`) and whether Fire was freshly `pressed`.
function Stroke:step(fire, dir, dt)
  local new_press = fire and not self.fire_was
  local outcome = { began = false, stepped = 0, swung = false, pressed = new_press }
  self.fire_was = fire
  PHASES[self.phase](self, fire, dir, dt, new_press, outcome)
  return outcome
end

-- Locks the Paddle upright for `duration` seconds, whatever its Stroke was doing.
function Stroke:stagger(duration)
  self.phase, self.left, self.pending = "stagger", duration, false
end

-- Back upright with no Stroke left over, waiting for a fresh press of Fire. The face's side stays.
function Stroke:reset()
  self.phase, self.wind, self.left, self.wound, self.swing_amount = "upright", 0, 0, 0, 0
  self.pending, self.fire_was = false, true
end

return Stroke
