-- Draws the Court flat from above (ADR-0016): the Net, the Walls and the pieces in play. It alone
-- turns Court units into pixels.

local Colours = require("src.colours")
local Measures = require("src.measures")
local Opening = require("src.opening")
local SoftCircle = require("src.soft_circle")

local View = {}

View.WIDTH, View.HEIGHT = 480, 270
View.WALL_H = 10 -- how thick a Wall is
View.PADDLE_COLOURS = { Colours.CYAN, Colours.ORANGE } -- each player's
View.PADDLE_DARK = { Colours.CYAN_DARK, Colours.ORANGE_DARK } -- and its shade

local SCALE = 12 -- pixels to a Court unit
View.BALL_R = Measures.BALL_R * SCALE -- the Ball's radius, in pixels

local CENTRE_X, CENTRE_Y = View.WIDTH / 2, View.HEIGHT / 2
local WALL_H, WALL_EDGE = View.WALL_H, 4 -- how much of a Wall is its side
local SHADOW_X, SHADOW_Y = 2, 4 -- how far a piece's shadow falls from it
local SHADOW_ALPHA = 0.6
local NET_GAP, NET_DASH, NET_W = 1, 0.5, 0.3 -- in Court units

local POP_PAST = 1.9 -- how far past its size a piece pops as it arrives
local STRIPE_W = 4 -- the stripe along a turned Paddle, in pixels
local TREMBLE, TREMBLE_RATE = 1.5, 90 -- a Staggered Paddle's, in pixels and radians a second
local FLASH_HZ, FLICKER_HZ = 12, 20
local STAGGER_RIM = 2 -- how much of a Staggered Paddle keeps its colour, in pixels
local SQUASH_THIN, SQUASH_LONG = 0.35, 0.12 -- how much of its size a squashed Paddle loses and gains
local TINT_W, TINT_GLOW_W, TINT_RATE = 3, 5, 8 -- a Magnet's tint along the face and its glow, in pixels, and how fast it wavers
local SQUASH_BACK, GIVE_BACK = 2, 6 -- how far a Return and a Block push a Paddle back, in pixels

-- Where a point of the Court is on the screen.
function View.to_screen(x, z)
  return CENTRE_X + x * SCALE, CENTRE_Y + z * SCALE
end

-- Where a point of the screen is on the Court.
function View.to_court(x, y)
  return (x - CENTRE_X) / SCALE, (y - CENTRE_Y) / SCALE
end

-- How long something as long as `pixels` is on the Court.
function View.to_court_length(pixels)
  return pixels / SCALE
end

-- How many pixels something so long on the Court is.
function View.from_court_length(length)
  return length * SCALE
end

local LEFT, TOP = View.to_screen(-Measures.HALF_W, -Measures.HALF_H)
local RIGHT, BOTTOM = View.to_screen(Measures.HALF_W, Measures.HALF_H)
TOP, BOTTOM = util.round(TOP), util.round(BOTTOM)

-- The Court's floor on the screen.
View.COURT = { x = LEFT, y = TOP, w = RIGHT - LEFT, h = BOTTOM - TOP }

-- How big something is that began to pop up `since` seconds ago and takes `duration`: from 0,
-- a little past its size, then 1.
function View.pop(since, duration)
  local t = util.clamp(since / duration, 0, 1) - 1
  return 1 + (POP_PAST + 1) * t ^ 3 + POP_PAST * t ^ 2
end

-- The Net, a dash lit from the top for each Return of the Rally.
function View.draw_net(session)
  local n = 0
  local w, h = util.round(NET_W * SCALE), NET_DASH * SCALE
  local z = -Measures.HALF_H + NET_GAP / 2
  while z < Measures.HALF_H do
    local x, y = View.to_screen(0, z)
    n = n + 1
    local lit = n <= session.rally.length
    gfx.rect_fill(x - w / 2, util.round(y - h / 2), w, h, lit and Colours.YELLOW or Colours.GREY, 0.7)
    z = z + NET_GAP
  end
end

-- A Wall seen from above, `y` its top edge: its top, lit along the far edge, its side below that,
-- and its shadow.
local function draw_wall(y)
  gfx.rect_fill(LEFT, y + WALL_H, RIGHT - LEFT, SHADOW_Y, Colours.SHADOW, SHADOW_ALPHA)
  gfx.rect_fill(LEFT, y, RIGHT - LEFT, WALL_H - WALL_EDGE, Colours.WALL)
  gfx.rect_fill(LEFT, y, RIGHT - LEFT, 1, Colours.WHITE)
  gfx.rect_fill(LEFT, y + WALL_H - WALL_EDGE, RIGHT - LEFT, WALL_EDGE, Colours.WALL_DARK)
end

-- The Playground's end Wall whose left edge is at `x`, joining the top Wall to the bottom one.
local function draw_end_wall(x)
  local top, bottom = TOP - WALL_H, BOTTOM + WALL_H
  gfx.rect_fill(x + WALL_H, TOP + SHADOW_Y, SHADOW_X, BOTTOM - TOP - SHADOW_Y, Colours.SHADOW, SHADOW_ALPHA)
  gfx.rect_fill(x, top, WALL_H, bottom - top - WALL_EDGE, Colours.WALL)
  gfx.rect_fill(x, top, WALL_H, 1, Colours.WHITE)
  gfx.rect_fill(x, bottom - WALL_EDGE, WALL_H, WALL_EDGE, Colours.WALL_DARK)
end

-- A capsule `along` either side of its centre and `r` around, turned by `rot` as the collisions
-- turn it. All in pixels.
local function draw_capsule(x, y, along, r, rot, colour, alpha)
  local dx, dy = math.sin(rot) * along, math.cos(rot) * along
  gfx.line_ex(x - dx, y - dy, x + dx, y + dy, r * 2, colour, alpha)
  gfx.circ_fill(x - dx, y - dy, r, colour, alpha)
  gfx.circ_fill(x + dx, y + dy, r, colour, alpha)
end

-- A Paddle's shadow, and its shade out to its rim.
local function draw_base(player, x, y, along, r, rot)
  draw_capsule(x + SHADOW_X, y + SHADOW_Y, along, r, rot, Colours.SHADOW)
  draw_capsule(x, y, along, r, rot, View.PADDLE_DARK[player])
end

local function draw_body(player, x, y, along, r, rot)
  draw_base(player, x, y, along, r, rot)
  draw_capsule(x, y, along, r - 1, rot, View.PADDLE_COLOURS[player])
end

-- A turned Paddle: its Backward half, which Smashes, lit, and its Forward half left dark. The
-- colour is never drawn under the Forward half, or it shows through along the edge.
local function draw_turned_body(player, face, x, y, along, r, rot)
  local end_x, end_y = x + math.sin(rot) * along * face, y + math.cos(rot) * along * face
  draw_base(player, x, y, along, r, rot)
  gfx.line_ex(x, y, end_x, end_y, r * 2 - 2, View.PADDLE_COLOURS[player])
  gfx.circ_fill(end_x, end_y, r - 1, View.PADDLE_COLOURS[player])
  gfx.line_ex(x, y, end_x, end_y, STRIPE_W, Colours.YELLOW)
end

-- A Paddle in a Stroke at a pixel, as long as one starts, for a picture of one: `rot` as on the Court, `face` as its Stroke's.
function View.draw_turned_paddle(player, face, x, y, rot)
  local along, r = (Measures.PADDLE_HALF_H - Measures.CAPSULE_R) * SCALE, Measures.CAPSULE_R * SCALE
  draw_turned_body(player, face, x, y, along, r, rot)
end

-- A Magnet's tint along the face of a Paddle at a pixel, the side towards the Net.
local function draw_tint(side, x, y, along, r, rot, time)
  local off = -side * (r - TINT_W / 2)
  local face_x, face_y = x + math.cos(rot) * off, y - math.sin(rot) * off
  draw_capsule(face_x, face_y, along, TINT_GLOW_W / 2, rot, Colours.MAGENTA, 0.35 + 0.2 * math.sin(time * TINT_RATE))
  draw_capsule(face_x, face_y, along, TINT_W / 2, rot, Colours.MAGENTA)
end

-- In the Opening a Paddle pops up as a ball, then grows to its length. A Return squashes it against
-- its end of the Court, and a Block makes it give way: `look` says how much of each is left (0 to 1),
-- and its `growth` how much of a change of length is still to show. `magnet` tints the face.
local function draw_paddle(paddle, look, magnet, opening, blend, time)
  local since = opening:since_paddles()
  if since <= 0 then return end
  local growth = look.growth
  local z = util.lerp(paddle.prev_z, paddle.z, blend) + growth.slide
  local rot = util.lerp(paddle.prev_rot, paddle:rot(), blend)
  local x, y = View.to_screen(paddle.side * Measures.PADDLE_X, z)
  local along = (paddle:capsule_half() - growth.length) * SCALE * View.pop(since - Opening.PADDLE_POP, Opening.PADDLE_GROW)
  local r = Measures.CAPSULE_R * SCALE * View.pop(since, Opening.PADDLE_POP)
  x = x + paddle.side * (look.squash * SQUASH_BACK + look.give * GIVE_BACK)
  along, r = along * (1 + look.squash * SQUASH_LONG), r * (1 - look.squash * SQUASH_THIN)
  if paddle.stroke:is_staggered() then
    x = x + math.sin(time * TREMBLE_RATE) * TREMBLE
  end
  if paddle.stroke:is_turned() then
    draw_turned_body(paddle.player, paddle.stroke.face, x, y, along, r, rot)
  else
    draw_body(paddle.player, x, y, along, r, rot)
  end
  if magnet then draw_tint(paddle.side, x, y, along, r, rot, time) end
  -- A Stagger flashes inside the Paddle's own colour, so it's still clear whose it is.
  if paddle.stroke:is_staggered() and not util.flash(time, FLASH_HZ) then
    draw_capsule(x, y, along, r - STAGGER_RIM, rot, Colours.WHITE)
  end
end

-- A Ball at a pixel, `r` pixels around: burning when `smashed` (the Fire look), dull when `blocked`,
-- white otherwise.
function View.draw_ball_at(x, y, r, look, time)
  SoftCircle.draw(x + SHADOW_X, y + SHADOW_Y, r, Colours.SHADOW)
  if look == "smashed" then
    local flicker = util.flash(time, FLICKER_HZ)
    SoftCircle.draw(x, y, r + (flicker and 1.5 or 0.5), Colours.ORANGE)
    SoftCircle.draw(x, y, r - (flicker and 0.5 or 1), Colours.YELLOW)
  elseif look == "blocked" then
    SoftCircle.draw(x, y, r, Colours.WALL_DARK)
    SoftCircle.draw(x, y, r - 1, Colours.GREY)
  else
    SoftCircle.draw(x, y, r, Colours.WHITE)
  end
end

-- A Ball in play, once it arrives.
local function draw_ball(ball, session, blend, time)
  local x, y = View.to_screen(util.lerp(ball.prev_x, ball.x, blend), util.lerp(ball.prev_z, ball.z, blend))
  local r = View.BALL_R * View.pop(session.opening:since_ball(), Opening.BALL_POP)
  if r <= 0 then return end
  View.draw_ball_at(x, y, r, ball.smashed and "smashed" or ball.blocked and "blocked", time)
end

-- Both Walls, for a screen with no pieces in play.
function View.draw_walls()
  draw_wall(TOP - WALL_H)
  draw_wall(BOTTOM)
end

-- Draws the Walls and the pieces in play, `blend` (0 to 1) of the way from the Session's last step
-- but one to its last. `looks` is each Paddle's `squash`, `give` and `growth`, and `time` how long the game has
-- run, for what flickers.
function View.draw_pieces(session, looks, blend, time)
  draw_wall(TOP - WALL_H)
  for _, paddle in ipairs(session:paddles_in_play()) do
    draw_paddle(paddle, looks[paddle.player], session.pickups:has(paddle.player, "magnet"), session.opening, blend, time)
  end
  if session.phase ~= "out" then
    for _, ball in ipairs(session.balls) do draw_ball(ball, session, blend, time) end
  end
  draw_wall(BOTTOM)
  if session.court.end_walls then
    draw_end_wall(LEFT - WALL_H)
    draw_end_wall(RIGHT)
  end
end

return View
