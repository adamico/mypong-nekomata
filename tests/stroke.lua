-- A Stroke's rules: the Twist, its Swing and a Stagger.

local Stroke = require("src.stroke")
local T = require("tests.support")

local DT, UP = T.DT, -1

local tests = {}

-- Steps `stroke` for `seconds` with Fire and the direction held as given; returns every step's outcome.
local function hold(stroke, fire, dir, seconds)
  local outcomes, t = {}, 0
  while t < seconds - 1e-9 do
    table.insert(outcomes, stroke:step(fire, dir, DT))
    t = t + DT
  end
  return outcomes
end

-- A Stroke Twisted up on a fresh press of Fire, still held.
local function twisted()
  local stroke = Stroke.new()
  stroke:step(false, 0, DT)
  stroke:step(true, UP, DT)
  return stroke
end

-- A Stroke wound up to `wound` steps, Fire still held.
local function wound_up(wound)
  local stroke = twisted()
  hold(stroke, true, 0, Stroke.TWIST_STEP_T * (wound - 1) + DT / 2)
  T.equal(stroke:amount(), wound)
  return stroke
end

tests["Fire held with no direction starts no Twist; pointing while still holding it does"] = function()
  local stroke = Stroke.new()
  hold(stroke, false, 0, DT)
  hold(stroke, true, 0, 0.5)
  T.ok(stroke:is_upright())
  local outcome = stroke:step(true, UP, DT)
  T.ok(outcome.began)
  T.ok(stroke:is_twisting())
  T.equal(stroke.face, UP)
  T.equal(stroke:amount(), 1)
end

tests["a Twist winds up a step every 0.08 seconds, reported each time, up to 3"] = function()
  local stroke, grew = twisted(), {}
  for i, outcome in ipairs(hold(stroke, true, 0, 1)) do
    if outcome.stepped > 0 then
      table.insert(grew, outcome.stepped)
      T.near(i * DT, 0.08 * #grew, 2 * DT)
    end
  end
  T.same_list(grew, { 2, 3 })
  T.equal(stroke:amount(), 3)
end

tests["letting go of Fire Swings once, with the wind-up reached, and every Swing takes as long to reach upright"] = function()
  for wound = 1, 3 do
    local stroke = wound_up(wound)
    local swung, to_upright = 0, 0
    repeat
      if stroke:step(false, 0, DT).swung then swung = swung + 1 end
      if stroke:amount() > 0 then to_upright = to_upright + 1 end
    until not stroke:is_swinging()
    T.equal(swung, 1)
    T.equal(stroke.wound, wound)
    T.near(to_upright * DT, 0.04, DT, "wind-up " .. wound)
  end
end

tests["the Swing overshoots past upright further the more it was wound up, then settles upright"] = function()
  for wound, overshoot in ipairs({ 0.6, 2, 4.5 }) do
    local stroke = wound_up(wound)
    local low = 0
    for _ = 1, 120 do
      stroke:step(false, 0, DT)
      low = math.min(low, stroke:amount())
    end
    T.ok(stroke:is_upright(), "settled")
    T.equal(stroke:amount(), 0)
    T.equal(low, -overshoot)
  end
end

tests["a Paddle is turned while it can Smash: in a Twist and its Swing, not as it settles"] = function()
  local stroke = wound_up(2)
  T.ok(stroke:is_turned())
  stroke:step(false, 0, DT)
  T.ok(stroke:is_turned())
  while stroke:is_swinging() do stroke:step(false, 0, DT) end
  T.ok(not stroke:is_turned())
  T.ok(not stroke:is_upright())
end

tests["a Stagger mid-Twist ends the Stroke and blocks a Twist until it runs out"] = function()
  local stroke = wound_up(2)
  stroke:stagger(0.5)
  T.ok(stroke:is_staggered() and not stroke:is_upright() and not stroke:is_twisting())
  T.equal(stroke:amount(), 0)
  hold(stroke, false, 0, DT)
  for _, outcome in ipairs(hold(stroke, true, UP, 0.3)) do T.ok(not outcome.began) end
  T.ok(stroke:is_staggered() and not stroke:is_upright(), "not free to move or Twist")
  hold(stroke, true, UP, 0.25)
  T.ok(stroke:is_upright(), "the Stagger ran out, and a Fire held through it starts no Twist")
  hold(stroke, false, 0, DT)
  T.ok(stroke:step(true, UP, DT).began, "a fresh press does")
end

tests["reset mid-Swing leaves the Stroke upright with nothing left over, waiting for a fresh press"] = function()
  local stroke = wound_up(3)
  hold(stroke, false, 0, DT * 3)
  T.ok(stroke:is_swinging())
  stroke:reset()
  T.ok(stroke:is_upright())
  T.equal(stroke:amount(), 0)
  T.equal(stroke.wound, 0)
  T.ok(not stroke:step(true, UP, DT).began, "a Fire held through the reset starts no Twist")
  hold(stroke, false, 0, DT)
  stroke:step(true, UP, DT)
  hold(stroke, true, 0, Stroke.TWIST_STEP_T / 2)
  T.equal(stroke:amount(), 1, "the next Twist starts from its first step")
end

return tests
