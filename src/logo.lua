-- The game's name as its own pieces: cyan's letters and orange's are made of Paddles, and the O
-- is the Ball between them, burning from a Smash.

local Colours = require("src.colours")
local View = require("src.view")

local Logo = {}

local R, HEIGHT = 7, 42 -- half a letter's thickness, and its height from line to line
local GAP = 5
local BALL_R = 25
local SHADOW_X, SHADOW_Y = 3, 6
local LETTER_POP, LETTER_GAP = 0.35, 0.07 -- seconds: how long each takes to pop up, and how far apart
local FLAMES, FLAME_H = 9, 9 -- the tongues of fire over the Ball, and how high they lick

Logo.HEIGHT = HEIGHT + 2 * R

-- Points round part of an oval, for a letter's curve. Angles in degrees, clockwise from the right.
local function curve(x, y, rx, ry, from, to)
  local points = {}
  for i = 0, 10 do
    local angle = math.rad(util.lerp(from, to, i / 10))
    table.insert(points, x + math.cos(angle) * rx)
    table.insert(points, y + math.sin(angle) * ry)
  end
  return points
end

local function joined(...)
  local points = {}
  for _, part in ipairs({ ... }) do table.move(part, 1, #part, #points + 1, points) end
  return points
end

-- Each letter's width and its lines, each a list of points: x, y, x, y...
local LETTERS = {
  { player = 1, w = 36, { 0, 42, 0, 0, 18, 25, 36, 0, 36, 42 } },
  { player = 1, w = 32, { 0, 0, 16, 21, 32, 0 }, { 16, 21, 16, 42 } },
  { player = 1, w = 26, joined({ 0, 42, 0, 0 }, curve(13, 13, 13, 13, -90, 90), { 0, 26 }) },
  { ball = true, w = BALL_R * 2 - 2 * R },
  { player = 2, w = 32, { 0, 42, 0, 0, 32, 42, 32, 0 } },
  { player = 2, w = 34, joined(curve(18, 21, 18, 21, -50, -330), { 34, 24, 21, 24 }) },
}

local WIDTH = -GAP
for _, letter in ipairs(LETTERS) do WIDTH = WIDTH + letter.w + 2 * R + GAP end

local DARK = { Colours.CYAN_DARK, Colours.ORANGE_DARK }

-- A letter's lines, `r` around, sized by `size` from its middle at (x, y).
local function draw_lines(letter, x, y, r, size, colour, alpha)
  for _, points in ipairs(letter) do
    local last_x, last_y
    for i = 1, #points, 2 do
      local at_x, at_y = x + (points[i] - letter.w / 2) * size, y + (points[i + 1] - HEIGHT / 2) * size
      if last_x then gfx.line_ex(last_x, last_y, at_x, at_y, r * 2, colour, alpha) end
      gfx.circ_fill(at_x, at_y, r, colour, alpha)
      last_x, last_y = at_x, at_y
    end
  end
end

local function draw_letter(letter, x, y, size)
  draw_lines(letter, x + SHADOW_X, y + SHADOW_Y, R * size, size, Colours.SHADOW)
  draw_lines(letter, x, y, R * size, size, DARK[letter.player])
  draw_lines(letter, x, y - 1, (R - 1) * size, size, View.PADDLE_COLOURS[letter.player])
  draw_lines(letter, x - 1, y - 4, size, size, Colours.WHITE, 0.6)
end

-- The tongues of fire round the top of the Ball, each at its own pace.
local function draw_flames(x, y, r, time)
  for i = 1, FLAMES do
    local angle = math.rad(util.lerp(-170, -10, (i - 1) / (FLAMES - 1)))
    local foot_x, foot_y = x + math.cos(angle) * r * 0.9, y + math.sin(angle) * r * 0.9
    local lick = FLAME_H * (0.55 + 0.45 * math.sin(time * (7 + i % 4 * 2) + i * 2.3)) * (0.5 - math.sin(angle) / 2)
    local tip_x, tip_y = foot_x + math.cos(angle) * 3, foot_y - 3 - lick
    gfx.tri_fill(foot_x - 6, foot_y + 3, foot_x + 6, foot_y + 3, tip_x, tip_y, Colours.ORANGE)
  end
end

local function draw_ball(x, y, size, time)
  local r = BALL_R * size
  gfx.circ_fill(x + SHADOW_X, y + SHADOW_Y, r, Colours.SHADOW)
  if size >= 1 then draw_flames(x, y, r, time) end
  gfx.circ_fill(x, y, r, Colours.ORANGE)
  gfx.circ_fill(x, y + 1, r - 4, Colours.YELLOW)
  gfx.circ_fill(x, y + 3, r - 9, Colours.WHITE)
end

-- Draws it with (x, y) its middle, `age` seconds after it began to arrive. `time` makes the Ball burn.
function Logo.draw(x, y, age, time)
  local left = x - WIDTH / 2
  for i, letter in ipairs(LETTERS) do
    local size = View.pop(age - (i - 1) * LETTER_GAP, LETTER_POP)
    local middle = left + R + letter.w / 2
    if size > 0 then
      if letter.ball then draw_ball(middle, y, size, time) else draw_letter(letter, middle, y, size) end
    end
    left = left + letter.w + 2 * R + GAP
  end
end

return Logo
