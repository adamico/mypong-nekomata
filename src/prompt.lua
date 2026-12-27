-- A line that says what to press: words, with the keys drawn as keys among them.
--
--   Prompt.draw({ { "up", "down" }, "move  ", { "Space" }, "choose" }, x, y)

local Colours = require("src.colours")

local Prompt = {}

local GAP, KEY_GAP = 5, 2 -- between two items, and between two keys side by side
local KEY_H, KEY_PAD, ARROW_W = 11, 3, 5
local TEXT_TOP = 2 -- how far down in a line of text its letters' cells start

local function is_arrow(key)
  return key == "up" or key == "down" or key == "left" or key == "right"
end

local function key_width(key)
  return (is_arrow(key) and ARROW_W or neko.measure_text(key) - 1) + KEY_PAD * 2
end

local function item_width(item)
  if type(item) == "string" then return (neko.measure_text(item)) end
  local width = -KEY_GAP
  for _, key in ipairs(item) do width = width + key_width(key) + KEY_GAP end
  return width
end

function Prompt.width(items)
  local width = -GAP
  for _, item in ipairs(items) do width = width + item_width(item) + GAP end
  return width
end

-- An arrow in the 5x7 pixels letters take, (x, y) its top left.
local function draw_arrow(way, x, y, colour)
  for i = 0, 2 do
    if way == "up" then
      gfx.rect_fill(x + 2 - i, y + 1 + i, 1 + i * 2, 1, colour)
    elseif way == "down" then
      gfx.rect_fill(x + 2 - i, y + 5 - i, 1 + i * 2, 1, colour)
    elseif way == "left" then
      gfx.rect_fill(x + i, y + 3 - i, 1, 1 + i * 2, colour)
    else
      gfx.rect_fill(x + 4 - i, y + 3 - i, 1, 1 + i * 2, colour)
    end
  end
  if way == "up" or way == "down" then
    gfx.rect_fill(x + 2, y + 1, 1, 5, colour)
  else
    gfx.rect_fill(x, y + 3, 5, 1, colour)
  end
end

local function draw_key(key, x, y)
  local width = key_width(key)
  gfx.rect_fill(x, y + 2, width, KEY_H, Colours.WALL_DARK) -- its side, below its top
  gfx.rect_fill(x, y + 1, width, KEY_H - 1, Colours.WALL)
  gfx.rect_fill(x + 1, y, width - 2, 1, Colours.WHITE)
  if is_arrow(key) then
    draw_arrow(key, x + KEY_PAD, y + 2, Colours.SHADOW)
  else
    gfx.text(key, x + KEY_PAD, y - TEXT_TOP + 1, Colours.SHADOW)
  end
end

-- Draws `items` from (x, y), where a line of text at `y` would be: a string is words, and a table
-- the keys to draw side by side, "up", "down", "left" and "right" as arrows.
function Prompt.draw(items, x, y, colour)
  x, y = util.round(x), util.round(y)
  for _, item in ipairs(items) do
    if type(item) == "string" then
      gfx.text(item, x, y, colour or Colours.WHITE)
    else
      local key_x = x
      for _, key in ipairs(item) do
        draw_key(key, key_x, y + 1)
        key_x = key_x + key_width(key) + KEY_GAP
      end
    end
    x = x + item_width(item) + GAP
  end
end

return Prompt
