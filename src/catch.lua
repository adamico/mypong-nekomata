-- A Catch: a Ball held on a Paddle's face by a Magnet. It's kept on that Ball (`ball.catch`), and says where the
-- Ball is now and when its player lets go. How the Ball then leaves is the Court's `let_go`.

local JsMath = require("src.js_math")
local Measures = require("src.measures")

local clamp = JsMath.clamp
local HIGHEST = Measures.HALF_H - Measures.BALL_R -- how far up or down the Court a Ball's centre can be
local OFF_FACE = Measures.PADDLE_W / 2 + Measures.BALL_R

---@class Catch
---@field paddle Paddle
---@field incoming number        the Ball's speed across the Court as it was caught, which a Block halves
---@field private along number   where on the face it touched, from the Paddle's centre
---@field private left number    seconds until the Ball leaves by itself
---@field private tapped boolean a mouse player pressed the button and hasn't flicked yet
local Catch = {}
Catch.__index = Catch

Catch.TIME = 1.5 -- seconds

---@param paddle Paddle
---@param along number
---@param incoming number
function Catch.new(paddle, along, incoming)
  return setmetatable({ paddle = paddle, along = along, incoming = incoming, left = Catch.TIME, tapped = false }, Catch)
end

-- Where the Ball is now: on the Court, then along the face. It's the spot it touched, moved and turned with the
-- Paddle, or the nearest one on the face that's on a Paddle grown shorter and between the Walls.
---@return number x, number z, number along
function Catch:place()
  local paddle = self.paddle
  local reach, across = paddle.half_h + Measures.BALL_R, -paddle.side * OFF_FACE
  local along = clamp(self.along, -reach, reach)
  local x, z = paddle:from_local(across, along)
  if math.abs(z) > HIGHEST then
    local rot = paddle:rot()
    along = (clamp(z, -HIGHEST, HIGHEST) - paddle.z + across * math.sin(rot)) / math.cos(rot)
    x, z = paddle:from_local(across, along)
  end
  return x, z, along
end

-- One step of `dt`, after its Paddle's. Returns whether the Ball leaves now: its time is up, Fire was released from a
-- Twist, or tapped with no direction. A tap is the press itself, but a mouse player holds the button before they flick,
-- so theirs is over, and no Twist, once they let go of it.
---@param input Paddle.Input
---@param stroke { pressed: boolean, began: boolean, swung: boolean } the outcome of the Paddle's step
function Catch:step(input, stroke, dt)
  self.left = self.left - dt
  if self.left <= 1e-9 or stroke.swung then return true end
  if stroke.began then
    self.tapped = false
  elseif stroke.pressed then
    if not input.aim then return input.dir == 0 end
    self.tapped = true
  end
  return self.tapped and not input.fire
end

-- Has the Ball leave at the next step.
function Catch:run_out()
  self.left = 0
end

return Catch
