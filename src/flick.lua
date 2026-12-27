-- The flick rule: a mouse player points a Twist by moving the mouse, up or down (ADR-0014).

local JsMath = require("src.js_math")
local Measures = require("src.measures")

local clamp, sign = JsMath.clamp, JsMath.sign

---@class Flick
---@field last_aims table<integer, number> by player, in the last step
local Flick = {}
Flick.__index = Flick

local FAR_ENOUGH = 0.03 -- in Court units, from one rules step to the next

-- Where a mouse player points in a step: its direction (-1 up, 0, 1 down), from the last step's aim,
-- nil if there was none, to where the pointer is now, `z`. Returns the aim now too, kept where a
-- Paddle can go.
---@param last_aim number?
---@param z number
---@return integer dir, number aim
function Flick.read(last_aim, z)
  local aim = clamp(z, -Measures.PADDLE_MAX_Z, Measures.PADDLE_MAX_Z)
  local moved = aim - (last_aim or aim)
  return math.abs(moved) > FAR_ENOUGH and sign(moved) or 0, aim
end

function Flick.new()
  return setmetatable({ last_aims = {} }, Flick)
end

-- The inputs for `session`'s next step: `inputs`, with a mouse player's direction their flick's. Ask
-- at every step, so that a flick points in one alone. In a Smash's hitstop inputs go unread, and a
-- flick made meanwhile counts after it.
---@param session Session
---@param inputs Paddle.Input[]
function Flick:inputs(session, inputs)
  if session.hitstop > 0 then return inputs end
  local all = {}
  for player, input in ipairs(inputs) do
    if input.aim then
      local dir, aim = Flick.read(self.last_aims[player], input.aim)
      input = { dir = dir, fire = input.fire, aim = aim }
    end
    self.last_aims[player] = input.aim
    all[player] = input
  end
  return all
end

return Flick
