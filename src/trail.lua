-- What each Ball leaves behind it: a fire trail when Smashed, else fading copies, grey when
-- Blocked. A trail is a list of the places its `ball` has just been, newest first, so it bends where
-- the Ball bounced. `State` keeps the list of them.

local Colours = require("src.colours")
local SoftShapes = require("src.soft_shapes")
local View = require("src.view")

local Trail = {}

local LENGTH = 26 -- places, one for each step
local COPY_EVERY, COPY_ALPHA = 3, 0.4
local FULL_SPEED = 20 -- the Ball's speed at which its copies are at their clearest

-- A fire trail from the outside in: how much of its length each colour burns for, and how wide it
-- is where it leaves the Ball, in Balls.
local FLAMES = {
  { colour = Colours.RED, length = 1, width = 1.15 },
  { colour = Colours.ORANGE, length = 0.65, width = 0.95 },
  { colour = Colours.YELLOW, length = 0.3, width = 0.6 },
}
local LICK, LICK_RATE = 1.6, 55 -- how far the flames waver, in pixels, and radians a second

-- Each place keeps where the Ball came from in that step, and how it looked.
local function add_place(trail, ball)
  table.insert(trail, 1, {
    x = ball.x, z = ball.z, prev_x = ball.prev_x, prev_z = ball.prev_z,
    look = ball.smashed and "fire" or ball.blocked and "dull" or "plain",
    clear = math.min(1, math.sqrt(ball.vx ^ 2 + ball.vz ^ 2) / FULL_SPEED),
  })
  trail[LENGTH + 1] = nil
end

-- One step of the Session. The trail of a Ball no longer in play runs out, then goes.
function Trail.follow(trails, session)
  if session.hitstop > 0 then return end
  local flying = {}
  for _, ball in ipairs(session.phase == "rally" and session.balls or {}) do flying[ball] = true end
  for i = #trails, 1, -1 do
    local trail = trails[i]
    if flying[trail.ball] then
      add_place(trail, trail.ball)
      flying[trail.ball] = nil
    else
      trail[#trail] = nil
      if #trail == 0 then table.remove(trails, i) end
    end
  end
  for _, ball in ipairs(session.balls) do
    if flying[ball] then
      local trail = { ball = ball }
      add_place(trail, ball)
      table.insert(trails, trail)
    end
  end
end

-- Where a place is on the screen, blended as the Ball is, so that they move together.
local function on_screen(place, blend)
  return View.to_screen(util.lerp(place.prev_x, place.x, blend), util.lerp(place.prev_z, place.z, blend))
end

local function draw_flame(trail, flame, blend, time)
  local last = math.min(#trail, math.floor(LENGTH * flame.length))
  local top, bottom = View.COURT.y, View.COURT.y + View.COURT.h
  local near_x, near_y
  for i = 2, last do
    local place = trail[i]
    if place.look ~= "fire" then return end
    local along = i / (LENGTH * flame.length)
    local size = View.BALL_R * flame.width * (1 - along)
    local x, y = on_screen(place, blend)
    y = util.clamp(y + math.sin(time * LICK_RATE + i * 1.3) * LICK * along * 2, top + size, bottom - size)
    if near_x then gfx.line_ex(near_x, near_y, x, y, math.max(1, size * 2), flame.colour) end
    gfx.circ_fill(x, y, size, flame.colour)
    near_x, near_y = x, y
  end
end

local function draw_copies(trail, blend)
  for i = #trail - #trail % COPY_EVERY, COPY_EVERY, -COPY_EVERY do
    local place, left = trail[i], 1 - i / (LENGTH + 1)
    if place.look ~= "fire" then
      local x, y = on_screen(place, blend)
      local colour = place.look == "dull" and Colours.GREY or Colours.WHITE
      SoftShapes.circle(x, y, View.BALL_R * (0.4 + 0.5 * left), colour, COPY_ALPHA * left * place.clear)
    end
  end
end

-- `blend` is how much of the last step to draw, and `time` how long the game has run, for the flames.
function Trail.draw(trails, blend, time)
  for _, trail in ipairs(trails) do
    draw_copies(trail, blend)
    for _, flame in ipairs(FLAMES) do draw_flame(trail, flame, blend, time) end
  end
end

return Trail
