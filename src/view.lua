-- Draws the Court flat from above (ADR-0016). It turns Court units into pixels, and is the only
-- part that knows about pixels.

local Colours = require("src.colours")
local Measures = require("src.measures")

local View = {}

View.WIDTH, View.HEIGHT = 480, 270

local SCALE = 12 -- pixels to a Court unit
local CENTRE_X, CENTRE_Y = View.WIDTH / 2, View.HEIGHT / 2
local WALL_H, WALL_EDGE = 10, 3 -- how thick a Wall is, and how much of that is its side
local SHADOW_X, SHADOW_Y = 2, 4 -- how far a piece's shadow falls from it
local SHADOW_ALPHA = 0.6
local NET_GAP, NET_DASH, NET_W = 1, 0.5, 0.3 -- in Court units

local PADDLE_COLOURS = { Colours.CYAN, Colours.ORANGE }
local PADDLE_DARK = { Colours.CYAN_DARK, Colours.ORANGE_DARK }

-- Where a point of the Court is on the screen.
function View.to_screen(x, z)
  return CENTRE_X + x * SCALE, CENTRE_Y + z * SCALE
end

local LEFT, TOP = View.to_screen(-Measures.HALF_W, -Measures.HALF_H)
local RIGHT, BOTTOM = View.to_screen(Measures.HALF_W, Measures.HALF_H)
TOP, BOTTOM = util.round(TOP), util.round(BOTTOM)

local function draw_net()
  local w, h = util.round(NET_W * SCALE), NET_DASH * SCALE
  local z = -Measures.HALF_H + NET_GAP / 2
  while z < Measures.HALF_H do
    local x, y = View.to_screen(0, z)
    gfx.rect_fill(x - w / 2, util.round(y - h / 2), w, h, Colours.GREY, 0.7)
    z = z + NET_GAP
  end
end

-- A Wall seen from above, `y` its top edge: its top, its side below that, and its shadow.
local function draw_wall(y)
  gfx.rect_fill(LEFT, y + WALL_H, RIGHT - LEFT, SHADOW_Y, Colours.SHADOW, SHADOW_ALPHA)
  gfx.rect_fill(LEFT, y, RIGHT - LEFT, WALL_H - WALL_EDGE, Colours.WALL)
  gfx.rect_fill(LEFT, y + WALL_H - WALL_EDGE, RIGHT - LEFT, WALL_EDGE, Colours.WALL_DARK)
end

local function draw_court()
  gfx.rect_fill(LEFT, TOP, RIGHT - LEFT, BOTTOM - TOP, Colours.FLOOR)
  draw_net()
end

-- A capsule `along` either side of its centre and `r` around, turned by `rot` as the collisions
-- turn it. All in pixels.
local function draw_capsule(x, y, along, r, rot, colour, alpha)
  local dx, dy = math.sin(rot) * along, math.cos(rot) * along
  gfx.line_ex(x - dx, y - dy, x + dx, y + dy, r * 2, colour, alpha)
  gfx.circ_fill(x - dx, y - dy, r, colour, alpha)
  gfx.circ_fill(x + dx, y + dy, r, colour, alpha)
end

local function draw_paddle(paddle, blend)
  local z = util.lerp(paddle.prev_z, paddle.z, blend)
  local rot = util.lerp(paddle.prev_rot, paddle:rot(), blend)
  local x, y = View.to_screen(paddle.side * Measures.PADDLE_X, z)
  local along, r = Measures.CAPSULE_HALF * SCALE, Measures.CAPSULE_R * SCALE
  draw_capsule(x + SHADOW_X, y + SHADOW_Y, along, r, rot, Colours.SHADOW)
  draw_capsule(x, y, along, r, rot, PADDLE_DARK[paddle.player])
  draw_capsule(x, y, along, r - 1, rot, PADDLE_COLOURS[paddle.player])
end

local function draw_ball(ball, blend)
  local x, y = View.to_screen(util.lerp(ball.prev_x, ball.x, blend), util.lerp(ball.prev_z, ball.z, blend))
  local r = Measures.BALL_R * SCALE
  gfx.circ_fill(x + SHADOW_X, y + SHADOW_Y, r, Colours.SHADOW)
  gfx.circ_fill(x, y, r, Colours.WHITE)
end

-- Draws a Session, `blend` (0 to 1) of the way from its last step but one to its last.
function View.draw(session, blend)
  gfx.clear(Colours.BLACK)
  draw_court()
  draw_wall(TOP - WALL_H)
  for _, paddle in ipairs(session.paddles) do draw_paddle(paddle, blend) end
  if session.phase ~= "out" then draw_ball(session.ball, blend) end
  draw_wall(BOTTOM)
end

return View
