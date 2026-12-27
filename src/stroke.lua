-- A Paddle's Stroke: a Twist while Fire is held, and the Swing when it is let go. Its rules
-- aren't here yet (#3), so for now a Paddle is always upright, whatever its player does with
-- Fire, and a Stagger does nothing. This is all the Court and the Paddle ask of a Stroke.

---@class Stroke
---@field face integer  the side the face is turned to in the last Twist: -1 or 1, 0 before the first
---@field wound integer the wind-up the current Swing was let go from, in steps
local Stroke = {}
Stroke.__index = Stroke

function Stroke.new()
  return setmetatable({ face = 0, wound = 0 }, Stroke)
end

function Stroke:is_upright()
  return true
end

-- In a Swing's forward swing, where it Smashes or Blocks (ADR-0012).
function Stroke:is_swinging()
  return false
end

-- The Twist now in steps: positive turned towards the face.
function Stroke:amount()
  return 0
end

-- One step of `dt` with Fire held or not and the direction pressed (-1, 0 or 1). Returns what
-- happened: whether a Twist `began`, the step it `stepped` up to (0 for none) and whether a
-- Swing began (`swung`).
function Stroke:step(_fire, _dir, _dt)
  return { began = false, stepped = 0, swung = false }
end

-- Locks the Paddle upright for `duration` seconds, whatever its Stroke was doing.
function Stroke:stagger(_duration) end

-- Back upright with no Stroke left over, waiting for a fresh press of Fire.
function Stroke:reset() end

return Stroke
