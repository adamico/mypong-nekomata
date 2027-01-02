-- That a Ball's picture is where the Ball is, between two pixels too.

local SoftCircle = require("src.soft_circle")
local T = require("tests.support")

local tests = {}

-- The middle of what a soft circle draws and how many pixels it covers, each weighed by how clear it is.
local function picture(x, y, r)
  local sum_x, sum_y, area, real = 0, 0, 0, gfx
  local function add(at_x, at_y, clear)
    sum_x, sum_y, area = sum_x + (at_x + 0.5) * clear, sum_y + (at_y + 0.5) * clear, area + clear
  end
  gfx = {
    px = function(at_x, at_y, _, alpha) add(at_x, at_y, alpha) end,
    rect_fill = function(from, at_y, w, _, _, alpha)
      for at_x = from, from + w - 1 do add(at_x, at_y, alpha) end
    end,
  }
  local ok, message = pcall(SoftCircle.draw, x, y, r, 2)
  gfx = real
  if not ok then error(message, 0) end
  return sum_x / area, sum_y / area, area
end

tests["a Ball's picture moves as evenly as the Ball, whatever its speed"] = function()
  for _, speed in ipairs({ 0.3, 0.625, 1.5, 2.7 }) do -- pixels a frame
    for frame = 0, 20 do
      local x, y = 100 + speed * frame, 80 + speed * frame * 0.4
      local seen_x, seen_y = picture(x, y, 4.8)
      T.near(seen_x, x, 0.05, "across")
      T.near(seen_y, y, 0.05, "down")
    end
  end
end

tests["a Ball keeps its size between two pixels"] = function()
  for part = 0, 9 do
    local _, _, area = picture(100 + part / 10, 80, 4.8)
    T.near(area, math.pi * 4.8 ^ 2, 1)
  end
end

return tests
