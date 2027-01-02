-- Draws the Pick-ups: the one waiting on the Net, the icon of each kind, and what shows on the Court that a player has
-- one. To add a kind, give it an entry in `LOOKS`. What shows on a Paddle itself is src/view.lua's.

local Colours = require("src.colours")
local KINDS = require("src.pickup_kinds")
local Measures = require("src.measures")
local Pickups = require("src.pickups")
local View = require("src.view")

local PickupView = {}

PickupView.R = View.from_court_length(Pickups.R) -- the radius of the one waiting, in pixels

local PULSE_RATE, PULSE = 5, 1.5 -- the ring round the one waiting, in radians a second and pixels
local SHIELD_GLOWS = { { 14, 0.25 }, { 6, 0.8 } } -- how wide each is, in pixels, and how strong
local SHIELD_W, SHIELD_FLICKER = 2, 14 -- its line in pixels, and how fast its glow wavers

-- A shield: flat on top, and round its sides down to a point.
local function shield_icon(x, y)
  for _, part in ipairs({ { 8, Colours.WHITE }, { 6, Colours.BLUE } }) do
    local r, colour = part[1], part[2]
    gfx.rect_fill(x - r, y - r, r * 2, r, colour)
    gfx.tri_fill(x - r, y, x, y + r + 1, x + r, y, colour)
  end
  gfx.rect_fill(x - 1, y - 6, 2, 11, Colours.WHITE)
end

-- A Paddle upright, an arrow past either end.
local function long_paddle_icon(x, y)
  gfx.rect_fill(x - 2, y - 4, 4, 8, Colours.GREEN)
  for _, way in ipairs({ -1, 1 }) do
    gfx.tri_fill(x - 5, y + way * 5, x, y + way * 10, x + 5, y + way * 5, Colours.WHITE)
  end
end

-- A horseshoe magnet, its ends up.
local function magnet_icon(x, y)
  for _, part in ipairs({ { 8, 2, Colours.WHITE }, { 7, 3, Colours.MAGENTA } }) do
    local r, inner, colour = part[1], part[2], part[3]
    gfx.rect_fill(x - r, y - r, r * 2, r + 1, colour)
    gfx.circ_fill(x, y, r, colour)
    gfx.circ_fill(x, y, inner, Colours.SHADOW)
    gfx.rect_fill(x - inner, y - 9, inner * 2, 9, Colours.SHADOW)
  end
  for _, left in ipairs({ x - 7, x + 3 }) do gfx.rect_fill(left, y - 7, 4, 3, Colours.WHITE) end
end

-- Two Balls flying apart from one place.
local function split_icon(x, y)
  for _, way in ipairs({ -1, 1 }) do
    gfx.line_ex(x - 7, y, x + 4, y + way * 6, 2, Colours.ORANGE)
    gfx.circ_fill(x + 4, y + way * 6, 4, Colours.WHITE)
  end
end

-- The glowing line across `player`'s end of the Court, where their Shield meets the Ball.
local function draw_shield(player, session, time)
  local x = View.to_screen(session.paddles[player].side * Measures.HALF_W, 0)
  local court, colour = View.COURT, View.PADDLE_COLOURS[player]
  local waver = 0.8 + 0.2 * math.sin(time * SHIELD_FLICKER)
  for _, glow in ipairs(SHIELD_GLOWS) do
    gfx.rect_fill(x - glow[1] / 2, court.y, glow[1], court.h, colour, glow[2] * waver)
  end
  gfx.rect_fill(x - SHIELD_W / 2, court.y, SHIELD_W, court.h, Colours.WHITE)
end

-- What each kind looks like, by its key in src/pickup_kinds.lua:
--   icon    (x, y) its picture around a pixel, about 16 across
--   effect  (player, session, time) what shows on the Court while `player` has it, if anything does
local LOOKS = {
  shield = { icon = shield_icon, effect = draw_shield },

  magnet = { icon = magnet_icon }, -- and src/view.lua tints the Paddle's face

  long_paddle = { icon = long_paddle_icon }, -- it shows as the Paddle's own length

  split = { icon = split_icon },
}

-- The icon of a kind in its bubble around a pixel, the ring `r` pixels around.
function PickupView.draw_at(kind, x, y, r)
  r = r or PickupView.R
  gfx.circ_fill(x, y, r, Colours.SHADOW)
  gfx.circ_ex(x, y, r, 2, Colours.YELLOW)
  LOOKS[kind].icon(x, y)
end

-- The one waiting and what both players have, over the floor and under the pieces in play. `time` is how long the game has run.
---@param session Session
function PickupView.draw(session, time)
  local pickups = session.pickups
  for player in ipairs(session.paddles) do
    for _, kind in ipairs(KINDS) do
      local effect = LOOKS[kind.key].effect
      if effect and pickups:has(player, kind.key) then effect(player, session, time) end
    end
  end
  if pickups.waiting then
    local x, y = View.to_screen(0, pickups.waiting.z)
    PickupView.draw_at(pickups.waiting.kind, util.round(x), util.round(y), PickupView.R + math.sin(time * PULSE_RATE) * PULSE)
  end
end

return PickupView
