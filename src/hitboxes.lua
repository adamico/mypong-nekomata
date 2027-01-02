-- The Playground's hitboxes: the shapes the collisions of src/court.lua use, as outlines on the Court,
-- drawn over the pieces in play where the rules have them now.

local Colours = require("src.colours")
local Measures = require("src.measures")
local View = require("src.view")

local Hitboxes = {}

local ROUND_STEPS = 12 -- lines in each rounded end
local FORWARD_ALPHA = 0.45

-- A point in a Paddle's own frame, on the Court.
local function on_court(paddle, across, along)
  local x, z = paddle:from_local(across, along)
  return { x = x, z = z }
end

-- A Paddle's body, the capsule a Side touch is a touch of: its outline's corners, in order.
---@param paddle Paddle
function Hitboxes.body(paddle)
  local points, half, r = {}, Measures.CAPSULE_HALF, Measures.CAPSULE_R
  for _, way in ipairs({ 1, -1 }) do
    for i = 0, ROUND_STEPS do
      local angle = math.pi * i / ROUND_STEPS
      table.insert(points, on_court(paddle, way * math.cos(angle) * r, way * (half + math.sin(angle) * r)))
    end
  end
  return points
end

-- A Paddle's face, the line a Return meets with the Ball's leading edge: its top and its bottom half,
-- each `from` the middle `to` its end, a Ball's radius past the Paddle's. `forward` is the Forward half
-- of a turned Paddle, which Blocks.
---@param paddle Paddle
function Hitboxes.face(paddle)
  local across, halves = -paddle.side * Measures.PADDLE_W / 2, {}
  for i, way in ipairs({ -1, 1 }) do
    halves[i] = {
      from = on_court(paddle, across, 0), to = on_court(paddle, across, way * (Measures.PADDLE_HALF_H + Measures.BALL_R)),
      forward = paddle.stroke:is_turned() and way ~= paddle.stroke.face,
    }
  end
  return halves
end

local function draw_line(from, to, alpha)
  local x1, y1 = View.to_screen(from.x, from.z)
  local x2, y2 = View.to_screen(to.x, to.z)
  gfx.line(x1, y1, x2, y2, Colours.RED, alpha)
end

-- Those of each Ball and of each Paddle someone plays, once they have arrived.
---@param session Session
function Hitboxes.draw(session)
  local opening = session.opening
  if opening:is_over() then
    for _, ball in ipairs(session.balls) do
      local x, y = View.to_screen(ball.x, ball.z)
      gfx.circ(x, y, View.BALL_R, Colours.RED)
    end
  end
  if not opening:paddles_are_in() then return end
  for _, paddle in ipairs(session:paddles_in_play()) do
    local body = Hitboxes.body(paddle)
    for i, point in ipairs(body) do draw_line(point, body[i % #body + 1], 1) end
    for _, half in ipairs(Hitboxes.face(paddle)) do draw_line(half.from, half.to, half.forward and FORWARD_ALPHA or 1) end
  end
end

return Hitboxes
