-- The flick rule: a mouse player points a Twist by moving the mouse, up or down (ADR-0014).

local JsMath = require("src.js_math")

local clamp, sign = JsMath.clamp, JsMath.sign

---@class Flick
---@field last_aims table<integer, number> by player, in the last step, as the mouse gave them
local Flick = {}
Flick.__index = Flick

local FAR_ENOUGH = 0.03 -- in Court units, from one rules step to the next

-- Where a mouse player points in a step: its direction (-1 up, 0, 1 down), from the last step's aim,
-- nil if there was none, to where the pointer is now, `z`. Both are kept where their Paddle can go,
-- `max_z` from the middle at most, so a Paddle that changes length makes no flick. Returns the aim
-- now too.
---@param last_aim number?
---@param z number
---@param max_z number
---@return integer dir, number aim
function Flick.read(last_aim, z, max_z)
  local aim = clamp(z, -max_z, max_z)
  local moved = aim - clamp(last_aim or aim, -max_z, max_z)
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
    all[player] = input
    if input.aim then
      local dir, aim = Flick.read(self.last_aims[player], input.aim, session.paddles[player]:max_z())
      all[player] = { dir = dir, fire = input.fire, aim = aim }
    end
    self.last_aims[player] = input.aim
  end
  return all
end

return Flick
