-- The icon of each Achievement, drawn by code (ADR-0016) in its frame: in its list, and wherever else one is told of. To
-- add one, give it an entry in `ICONS`.

local Colours = require("src.colours")

local AchievementIcons = {}

AchievementIcons.SIZE = 22 -- its frame, in pixels

-- What `paint` is for one that's locked: every colour as a grey about as light.
local GREYED = setmetatable({
  BLACK = Colours.BLACK, SHADOW = Colours.SHADOW, FLOOR = Colours.FLOOR,
  WHITE = Colours.GREY, YELLOW = Colours.GREY, CYAN = Colours.GREY, WALL = Colours.GREY,
}, { __index = function() return Colours.WALL_DARK end })

-- By the Achievement's id, `function(x, y, paint)`, which draws it around a pixel, within 9 of it. It takes its colours from
-- `paint`, by their names in src/colours.lua, so that it can be greyed.
---@type table<string, fun(x: integer, y: integer, paint: table<string, integer>)>
AchievementIcons.ICONS = {
  -- A cup.
  game_and_match = function(x, y, paint)
    for _, way in ipairs({ -1, 1 }) do gfx.circ_ex(x + way * 5, y - 4, 3, 1, paint.ORANGE) end
    gfx.rect_fill(x - 5, y - 8, 10, 6, paint.YELLOW)
    gfx.tri_fill(x - 5, y - 2, x, y + 4, x + 5, y - 2, paint.YELLOW)
    gfx.rect_fill(x - 1, y + 1, 2, 5, paint.YELLOW)
    gfx.rect_fill(x - 4, y + 5, 8, 3, paint.ORANGE)
    gfx.rect_fill(x - 3, y - 6, 2, 5, paint.WHITE)
  end,

  -- How a Rally is won.

  -- A Magnet with a burning Ball between its ends.
  hold_that_thought = function(x, y, paint)
    gfx.circ_fill(x, y + 1, 7, paint.MAGENTA)
    gfx.rect_fill(x - 7, y - 6, 14, 7, paint.MAGENTA)
    gfx.circ_fill(x, y + 1, 3, paint.SHADOW)
    gfx.rect_fill(x - 3, y - 6, 6, 7, paint.SHADOW)
    for _, left in ipairs({ x - 7, x + 3 }) do gfx.rect_fill(left, y - 6, 4, 3, paint.WHITE) end
    gfx.tri_fill(x - 2, y - 2, x, y - 9, x + 2, y - 2, paint.ORANGE)
    gfx.circ_fill(x, y - 1, 2, paint.YELLOW)
  end,

  -- A Ball that came past a Paddle's face and goes steeply off its end.
  off_the_rim = function(x, y, paint)
    gfx.rect_fill(x - 7, y - 1, 4, 9, paint.CYAN)
    gfx.line_ex(x + 8, y + 3, x - 4, y - 3, 2, paint.ORANGE)
    gfx.line_ex(x - 4, y - 3, x + 2, y - 6, 2, paint.ORANGE)
    gfx.circ_fill(x + 4, y - 6, 3, paint.WHITE)
  end,

  -- A fire extinguisher.
  extinguisher = function(x, y, paint)
    gfx.rect_fill(x - 3, y - 3, 8, 11, paint.RED)
    gfx.rect_fill(x - 2, y - 4, 6, 1, paint.RED)
    gfx.rect_fill(x - 3, y + 1, 8, 3, paint.WHITE)
    gfx.rect_fill(x, y - 7, 2, 3, paint.WHITE)
    gfx.rect_fill(x - 2, y - 8, 7, 2, paint.WHITE)
    gfx.line_ex(x - 1, y - 6, x - 6, y - 3, 2, paint.YELLOW)
    gfx.line_ex(x - 6, y - 3, x - 6, y + 3, 2, paint.YELLOW)
  end,

  -- Three burning Balls, one above the other.
  three_strikes = function(x, y, paint)
    for i = -1, 1 do
      local ball_x, ball_y = x + 4 + i * 2, y + i * 6
      gfx.tri_fill(ball_x - 11, ball_y, ball_x, ball_y + 2, ball_x, ball_y - 2, paint.ORANGE)
      gfx.circ_fill(ball_x, ball_y, 2, paint.YELLOW)
    end
  end,

  -- A long Rally, and its Pick-ups.

  -- A whole Match.

  -- Over all Matches.
}

-- The icon in its frame, whose middle is at a pixel, greyed while `is_locked`.
---@param id string
---@param is_locked? boolean
function AchievementIcons.draw(id, x, y, is_locked)
  local paint, half = is_locked and GREYED or Colours, AchievementIcons.SIZE // 2
  gfx.rect_fill(x - half, y - half, half * 2, half * 2, paint.SHADOW)
  gfx.rect(x - half, y - half, half * 2, half * 2, paint.YELLOW)
  AchievementIcons.ICONS[id](x, y, paint)
end

return AchievementIcons
