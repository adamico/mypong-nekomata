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

  -- A whole Match.

  -- A Paddle that shines, and the Ball in front of it.
  spotless = function(x, y, paint)
    gfx.rect_fill(x - 7, y - 8, 4, 16, paint.CYAN)
    gfx.circ_fill(x + 3, y + 4, 3, paint.WHITE)
    gfx.line(x + 4, y - 8, x + 4, y - 2, paint.YELLOW)
    gfx.line(x + 1, y - 5, x + 7, y - 5, paint.YELLOW)
  end,

  -- A snowflake.
  cold_hands = function(x, y, paint)
    for i = 0, 5 do
      local angle = i * math.pi / 3
      local function at(along, across)
        local cos, sin = math.sin(angle), -math.cos(angle)
        return x + cos * along - sin * across, y + sin * along + cos * across
      end
      local tip_x, tip_y = at(8, 0)
      local fork_x, fork_y = at(4, 0)
      gfx.line_ex(x, y, tip_x, tip_y, 1.5, paint.WHITE)
      for _, way in ipairs({ -1, 1 }) do
        local branch_x, branch_y = at(7, way * 3)
        gfx.line(fork_x, fork_y, branch_x, branch_y, paint.CYAN)
      end
    end
  end,

  -- 1000 between two lines, as on a scoreboard.
  four_figures = function(x, y, paint)
    for _, line_y in ipairs({ y - 7, y + 6 }) do gfx.rect_fill(x - 9, line_y, 18, 1, paint.ORANGE) end
    gfx.rect_fill(x - 8, y - 4, 2, 8, paint.YELLOW)
    for i = 0, 2 do
      gfx.rect_fill(x - 5 + i * 5, y - 4, 4, 8, paint.YELLOW)
      gfx.rect_fill(x - 4 + i * 5, y - 2, 2, 4, paint.SHADOW)
    end
  end,

  -- A crown that falls, upside down.
  dethroned = function(x, y, paint)
    gfx.rect_fill(x - 7, y - 7, 14, 3, paint.ORANGE)
    gfx.rect_fill(x - 7, y - 4, 14, 4, paint.YELLOW)
    for _, left in ipairs({ -7, -3, 2 }) do gfx.tri_fill(x + left, y, x + left + 2.5, y + 7, x + left + 5, y, paint.YELLOW) end
    for _, gem in ipairs({ -5, 0, 5 }) do gfx.rect_fill(x + gem - 1, y - 3, 2, 2, paint.RED) end
  end,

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
