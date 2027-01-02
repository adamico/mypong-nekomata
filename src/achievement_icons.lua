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

  -- Two sparkles, as on something just cleaned.
  spotless = function(x, y, paint)
    for _, sparkle in ipairs({ { x - 2, y + 1, 7, paint.WHITE }, { x + 6, y - 6, 2, paint.YELLOW } }) do
      local mid_x, mid_y, reach, colour = table.unpack(sparkle)
      for off = -reach, reach do
        local half = (reach - math.abs(off)) ^ 2 // (reach * 2) -- thin arms, and a wide middle
        gfx.rect_fill(mid_x + off, mid_y - half, 1, half * 2 + 1, colour)
        gfx.rect_fill(mid_x - half, mid_y + off, half * 2 + 1, 1, colour)
      end
    end
  end,

  -- A snowflake.
  cold_hands = function(x, y, paint)
    for i = 0, 5 do
      local angle = i * math.pi / 3
      local function at(along, across)
        local way_x, way_y = math.sin(angle), -math.cos(angle) -- along this arm: the first points up
        return x + way_x * along - way_y * across, y + way_y * along + way_x * across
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

  -- A crown knocked over, its points to the right.
  dethroned = function(x, y, paint)
    gfx.rect_fill(x - 8, y - 7, 3, 15, paint.ORANGE)
    gfx.rect_fill(x - 5, y - 7, 4, 15, paint.YELLOW)
    for row = -7, 7 do
      local from_point = math.min(math.abs(row), 7 - math.abs(row)) -- a point at each end and one in the middle
      gfx.rect_fill(x - 1, y + row, 7 - from_point * 2, 1, paint.YELLOW)
    end
    for _, point in ipairs({ -7, 0, 7 }) do gfx.rect_fill(x + 6, y + point - 1, 3, 3, paint.WHITE) end
  end,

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
