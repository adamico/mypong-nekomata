-- How a Paddle's picture follows a change of its length.

local Growth = require("src.growth")
local Paddle = require("src.paddle")
local T = require("tests.support")

local tests = {}

tests["a Paddle grows from its usual length and place, and shrinks back, within a moment"] = function()
  local growth, paddle = Growth.new(), Paddle.new(T.LEFT)
  local function shown() return paddle.half_h - growth.length, paddle.z + growth.slide end
  local function check(half_h, z, tolerance)
    local now_half_h, now_z = shown()
    T.near(now_half_h, half_h, tolerance, "half its length")
    T.near(now_z, z, tolerance, "its place")
  end
  paddle.z = 7.5 -- against the Wall
  Growth.follow(growth, paddle)
  check(2.1, 7.5, 1e-9)
  paddle:resize(3.15)
  Growth.follow(growth, paddle)
  check(2.1, 7.5, 1e-9)
  Growth.update(growth, 0.05)
  local half_h, z = shown()
  T.ok(half_h > 2.3 and half_h < 3, "it's growing")
  T.near(half_h + z, 9.6, 1e-9, "its end stays at the Wall")
  Growth.update(growth, 0.5)
  check(3.15, 6.45, 0.01)
  paddle:resize(2.1)
  Growth.follow(growth, paddle)
  check(3.15, 6.45, 0.01)
  Growth.update(growth, 0.5)
  check(2.1, 6.45, 0.01)
end

return tests
