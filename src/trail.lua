-- What the Ball leaves behind it: a fire trail when Smashed, else fading copies, grey when
-- Blocked. It's a list of the places the Ball has just been, newest first, kept in `State`, so it
-- bends where the Ball bounced.

local Colours = require("src.colours")
local Measures = require("src.measures")
local View = require("src.view")

local Trail = {}

local LENGTH = 26 -- places, one for each step
local COPY_EVERY, COPY_ALPHA = 3, 0.4
local FULL_SPEED = 20 -- the Ball's speed at which its copies are at their clearest
local BALL_R = Measures.BALL_R * View.SCALE

-- A fire trail from the outside in: how much of its length each colour burns for, and how wide it
-- is where it leaves the Ball, in Balls.
local FLAMES = {
  { colour = Colours.RED, length = 1, width = 1.15 },
  { colour = Colours.ORANGE, length = 0.65, width = 0.95 },
  { colour = Colours.YELLOW, length = 0.3, width = 0.6 },
}
local LICK, LICK_RATE = 1.6, 55 -- how far the flames waver, in pixels, and radians a second

-- One step of the Session. Each place keeps how the Ball looked there. With no Ball in play the
-- trail runs out.
function Trail.follow(trail, session)
  local ball, rally = session.ball, session.rally
  if session.phase == "rally" then
    if session.hitstop > 0 then return end
    table.insert(trail, 1, {
      x = ball.x, z = ball.z, look = rally.smashed and "fire" or rally.blocked and "dull" or "plain",
      clear = math.min(1, math.sqrt(ball.vx ^ 2 + ball.vz ^ 2) / FULL_SPEED),
    })
  else
    trail[#trail] = nil
  end
  trail[LENGTH + 1] = nil
end

local function draw_flame(trail, flame, time)
  local last = math.min(#trail, math.floor(LENGTH * flame.length))
  local top, bottom = View.COURT.y, View.COURT.y + View.COURT.h
  local near_x, near_y
  for i = 2, last do
    local place = trail[i]
    if place.look ~= "fire" then return end
    local along = i / (LENGTH * flame.length)
    local size = BALL_R * flame.width * (1 - along)
    local x, y = View.to_screen(place.x, place.z)
    y = util.clamp(y + math.sin(time * LICK_RATE + i * 1.3) * LICK * along * 2, top + size, bottom - size)
    if near_x then gfx.line_ex(near_x, near_y, x, y, math.max(1, size * 2), flame.colour) end
    gfx.circ_fill(x, y, size, flame.colour)
    near_x, near_y = x, y
  end
end

local function draw_copies(trail)
  for i = #trail - #trail % COPY_EVERY, COPY_EVERY, -COPY_EVERY do
    local place, left = trail[i], 1 - i / (LENGTH + 1)
    if place.look ~= "fire" then
      local x, y = View.to_screen(place.x, place.z)
      local colour = place.look == "dull" and Colours.GREY or Colours.WHITE
      gfx.circ_fill(x, y, BALL_R * (0.4 + 0.5 * left), colour, COPY_ALPHA * left * place.clear)
    end
  end
end

-- `time` is how long the game has run, for the flames.
function Trail.draw(trail, time)
  draw_copies(trail)
  for _, flame in ipairs(FLAMES) do draw_flame(trail, flame, time) end
end

return Trail
