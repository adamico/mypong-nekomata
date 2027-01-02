-- That the picture of a Ball or a Paddle is where it is, between two pixels too.

local SoftShapes = require("src.soft_shapes")
local T = require("tests.support")

local tests = {}

local BALL_R, PADDLE_R, PADDLE_ALONG = 4.8, 4.8, 20.4 -- in pixels

-- The middle of what `draw` draws and how many pixels it covers, each weighed by how clear it is.
local function picture(draw)
  local sum_x, sum_y, area, real = 0, 0, 0, gfx
  local function add(at_x, at_y, clear)
    T.ok(clear > 0 and clear <= 1, "a pixel's clearness")
    sum_x, sum_y, area = sum_x + (at_x + 0.5) * clear, sum_y + (at_y + 0.5) * clear, area + clear
  end
  gfx = {
    rect_fill = function(x, y, w, h, _, alpha)
      for at_y = y, y + h - 1 do
        for at_x = x, x + w - 1 do add(at_x, at_y, alpha) end
      end
    end,
  }
  local ok, message = pcall(draw)
  gfx = real
  if not ok then error(message, 0) end
  return sum_x / area, sum_y / area, area
end

local function ball(x, y)
  return picture(function() SoftShapes.circle(x, y, BALL_R, 2) end)
end

-- `shape` along a Paddle turned by `rot`, from `from` to `to` of the way from its middle to the middle of its end.
local function paddle(shape, x, y, rot, from, to)
  local dx, dy = math.sin(rot) * PADDLE_ALONG, math.cos(rot) * PADDLE_ALONG
  return picture(function()
    SoftShapes[shape](x + dx * from, y + dy * from, x + dx * to, y + dy * to, PADDLE_R, 2)
  end)
end

tests["a Ball's picture moves as evenly as the Ball, whatever its speed"] = function()
  for _, speed in ipairs({ 0.3, 0.625, 1.5, 2.7 }) do -- pixels a frame
    for frame = 0, 20 do
      local x, y = 100 + speed * frame, 80 + speed * frame * 0.4
      local seen_x, seen_y = ball(x, y)
      T.near(seen_x, x, 0.05, "across")
      T.near(seen_y, y, 0.05, "down")
    end
  end
end

tests["a Ball keeps its size between two pixels"] = function()
  for part = 0, 9 do
    local _, _, area = ball(100 + part / 10, 80)
    T.near(area, math.pi * BALL_R ^ 2, 1)
  end
end

tests["a Paddle's picture moves as evenly as the Paddle and keeps its size, at every angle"] = function()
  local size = math.pi * PADDLE_R ^ 2 + 4 * PADDLE_ALONG * PADDLE_R
  for _, rot in ipairs({ 0, 0.3, -0.5, math.pi / 2, 2.8 }) do
    for frame = 0, 10 do
      local y = 80 + 0.7 * frame
      local seen_x, seen_y, area = paddle("capsule", 100.3, y, rot, -1, 1)
      T.near(seen_x, 100.3, 0.05, "across")
      T.near(seen_y, y, 0.05, "down")
      T.near(area, size, size * 0.02, "its size")
    end
  end
end

tests["a turned Paddle's Backward half stops at its middle"] = function()
  for _, rot in ipairs({ 0, 0.5, -0.5, 2.8 }) do
    local _, _, half = paddle("half_capsule", 100.3, 80.6, rot, 0, 1)
    T.near(half, math.pi * PADDLE_R ^ 2 / 2 + 2 * PADDLE_ALONG * PADDLE_R, 4, "half of it")
    local _, _, bar = paddle("bar", 100.3, 80.6, rot, 0, 1)
    T.near(bar, 2 * PADDLE_ALONG * PADDLE_R, 4, "with no round end")
  end
end

return tests
