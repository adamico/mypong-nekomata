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

  -- A long Rally, and its Pick-ups.

  -- Three Pick-ups, each in its bubble.
  full_hands = function(x, y, paint)
    for _, each in ipairs({ { 0, -4, paint.BLUE }, { -5, 4, paint.GREEN }, { 5, 4, paint.MAGENTA } }) do
      gfx.circ_fill(x + each[1], y + each[2], 4, paint.YELLOW)
      gfx.circ_fill(x + each[1], y + each[2], 3, each[3])
    end
  end,

  -- A Ball's long way to and fro between two Paddles.
  marathon = function(x, y, paint)
    local turns = { { -5, -8 }, { 5, -4 }, { -5, 0 }, { 3, 4 } }
    for i = 2, #turns do
      local from, to = turns[i - 1], turns[i]
      gfx.line_ex(x + from[1], y + from[2], x + to[1], y + to[2], 1, paint.YELLOW)
    end
    gfx.rect_fill(x - 9, y - 8, 2, 16, paint.CYAN)
    gfx.rect_fill(x + 7, y - 8, 2, 16, paint.ORANGE)
    gfx.circ_fill(x + 3, y + 5, 3, paint.WHITE)
  end,

  -- A whole Match.

  -- Over all Matches.

  -- A tally of five.
  regular = function(x, y, paint)
    for i = 0, 3 do gfx.rect_fill(x - 7 + i * 4, y - 7, 2, 14, paint.WHITE) end
    gfx.line_ex(x - 9, y + 5, x + 9, y - 5, 2, paint.ORANGE)
  end,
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
