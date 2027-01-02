-- How a Paddle moves, turns, Staggers and changes hands.

local Paddle = require("src.paddle")
local T = require("tests.support")

local DT = T.DT
local DOWN, UP = 1, -1

local tests = {}

-- Steps `paddle` for `seconds` with the input held as given.
local function hold(paddle, input, seconds)
  local t = 0
  while t < seconds - 1e-9 do
    paddle:step({ dir = input.dir or 0, fire = input.fire or false, aim = input.aim, hustle = input.hustle }, DT)
    t = t + DT
  end
end

tests["on the keys a Paddle speeds up to its top speed of 15 and no further"] = function()
  local paddle = Paddle.new(T.LEFT)
  hold(paddle, { dir = DOWN }, 0.02)
  T.ok(paddle.vz > 0 and paddle.vz < 15)
  hold(paddle, { dir = DOWN }, 0.2)
  T.equal(paddle.vz, 15)
end

tests["a Paddle stops at the end of the Court, 7.5 from the middle"] = function()
  local paddle = Paddle.new(T.RIGHT)
  hold(paddle, { dir = DOWN }, 2)
  T.equal(paddle.z, 7.5)
  T.equal(paddle.vz, 0)
  hold(paddle, { dir = UP }, 2)
  T.equal(paddle.z, -7.5)
end

tests["a longer Paddle stops with its end at the Wall, and a shorter one goes nearer"] = function()
  for half_h, limit in pairs({ [3.15] = 6.45, [1.1] = 8.5 }) do
    local paddle = Paddle.new(T.RIGHT)
    paddle:resize(half_h)
    hold(paddle, { dir = DOWN }, 2)
    T.near(paddle.z, limit, 1e-9)
    hold(paddle, { dir = UP }, 2)
    T.near(paddle.z, -limit, 1e-9)
  end
end

tests["a Paddle that grows beside a Wall moves in to stay inside the Court, and the other keeps its length"] = function()
  local paddle, other = Paddle.new(T.LEFT), Paddle.new(T.RIGHT)
  hold(paddle, { dir = UP }, 2)
  hold(other, { dir = UP }, 2)
  paddle:resize(3.15)
  T.near(paddle.z, -6.45, 1e-9)
  hold(other, { dir = UP }, DT)
  T.equal(other.z, -7.5)
end

tests["reversing on the keys starts again from a standstill"] = function()
  local paddle = Paddle.new(T.LEFT)
  hold(paddle, { dir = DOWN }, 0.2)
  hold(paddle, { dir = UP }, DT)
  T.ok(paddle.vz < 0 and paddle.vz > -2, "vz " .. paddle.vz)
end

tests["letting go of the keys stops a Paddle at once"] = function()
  local paddle = Paddle.new(T.LEFT)
  hold(paddle, { dir = DOWN }, 0.2)
  local z = paddle.z
  hold(paddle, {}, DT)
  T.equal(paddle.vz, 0)
  T.equal(paddle.z, z)
end

tests["hustle caps the top speed at its share"] = function()
  local paddle = Paddle.new(T.RIGHT)
  hold(paddle, { dir = UP, hustle = 0.5 }, 0.3)
  T.equal(paddle.vz, -7.5)
end

tests["a mouse aim takes a Paddle straight to its spot in one step, with no top speed"] = function()
  local paddle = Paddle.new(T.LEFT)
  paddle:step({ dir = 0, fire = false, aim = 5 }, DT)
  T.equal(paddle.z, 5)
  T.equal(paddle.vz, 600)
end

tests["a Paddle stands still through a Twist and its Swing, and the step it comes upright"] = function()
  local paddle = Paddle.new(T.LEFT)
  hold(paddle, {}, DT)
  hold(paddle, { fire = true, dir = DOWN }, 0.3)
  T.ok(paddle.stroke:is_twisting())
  T.equal(paddle.z, 0)
  T.equal(paddle.vz, 0)
  local steps = 0
  while not paddle.stroke:is_upright() do
    hold(paddle, { dir = DOWN }, DT)
    steps = steps + 1
  end
  T.ok(steps > 1)
  T.equal(paddle.z, 0)
  T.equal(paddle.vz, 0)
  hold(paddle, { dir = DOWN }, DT)
  T.ok(paddle.z > 0)
end

tests["a mouse aim waits while the Paddle is in a Stroke"] = function()
  local paddle = Paddle.new(T.LEFT)
  hold(paddle, {}, DT)
  hold(paddle, { fire = true, dir = UP, aim = 3 }, 0.1)
  T.equal(paddle.z, 0)
  T.equal(paddle.vz, 0)
end

tests["a Stagger stops a moving Paddle at once and holds it still until it ends"] = function()
  local paddle = Paddle.new(T.RIGHT)
  hold(paddle, { dir = DOWN }, 0.2)
  local z = paddle.z
  paddle:stagger()
  T.equal(paddle.vz, 0)
  T.ok(paddle.stroke:is_staggered())
  while paddle.stroke:is_staggered() do hold(paddle, { dir = DOWN }, DT) end
  T.equal(paddle.z, z)
  hold(paddle, { dir = DOWN }, DT)
  T.ok(paddle.z > z)
end

-- A Paddle wound up 3 steps towards `face`, Fire still held.
local function wound(side, face)
  local paddle = Paddle.new(side)
  hold(paddle, {}, DT)
  hold(paddle, { fire = true, dir = face }, 0.5)
  return paddle
end

tests["upright a Paddle is not turned; wound up 3 steps it turns 0.553 rad, by its side and face"] = function()
  T.equal(Paddle.new(T.LEFT):rot(), 0)
  T.near(wound(T.LEFT, DOWN):rot(), -0.5529, 1e-4)
  T.near(wound(T.LEFT, UP):rot(), 0.5529, 1e-4)
  T.near(wound(T.RIGHT, DOWN):rot(), 0.5529, 1e-4)
end

tests["a point goes into a turned Paddle's own frame and back unchanged"] = function()
  local paddle = wound(T.RIGHT, UP)
  local lx, lz = paddle:to_local(14, 0)
  T.equal(lx, 0)
  T.equal(lz, 0)
  lx, lz = paddle:to_local(paddle:from_local(-0.8, 1.5))
  T.near(lx, -0.8, 1e-12)
  T.near(lz, 1.5, 1e-12)
end

tests["each step first keeps where the Paddle was and how it was turned"] = function()
  local paddle = Paddle.new(T.LEFT)
  hold(paddle, { dir = DOWN }, 0.1)
  local z = paddle.z
  hold(paddle, { dir = DOWN }, DT)
  T.equal(paddle.prev_z, z)
  T.ok(paddle.z > z)
  hold(paddle, { fire = true, dir = DOWN }, 0.3)
  hold(paddle, {}, DT)
  local rot = paddle:rot()
  hold(paddle, {}, DT)
  T.equal(paddle.prev_rot, rot)
  T.ok(paddle:rot() ~= rot)
end

tests["hold keeps where the Paddle is now as where it was, for a step it is not stepped"] = function()
  local paddle = Paddle.new(T.RIGHT)
  hold(paddle, { dir = UP }, 0.2)
  paddle:hold()
  T.equal(paddle.prev_z, paddle.z)
  T.equal(paddle.prev_rot, paddle:rot())
end

-- A Paddle moved off the middle, then wound up and still holding Fire.
local function busy(side)
  local paddle = Paddle.new(side)
  hold(paddle, { dir = DOWN }, 0.3)
  hold(paddle, {}, DT)
  hold(paddle, { fire = true, dir = UP }, 0.2)
  T.ok(paddle.stroke:is_twisting())
  return paddle
end

tests["release leaves a Paddle where it is, stopped, upright and waiting for a fresh press of Fire"] = function()
  local paddle = busy(T.RIGHT)
  local z = paddle.z
  T.ok(z > 1)
  paddle:release()
  T.same_list({ paddle.z, paddle.vz, paddle.prev_z, paddle.prev_rot, paddle:rot() }, { z, 0, z, 0, 0 })
  hold(paddle, { fire = true, dir = UP }, 0.1)
  T.ok(paddle.stroke:is_upright())
end

tests["Paddle.drive forecasts where a Paddle driven flat out from a standstill gets to, and when"] = function()
  local paddle = Paddle.new(T.LEFT)
  hold(paddle, { dir = DOWN }, 0.3)
  T.near(Paddle.drive(0.3, math.huge, DT), paddle.z, 1e-9)
  local driven, t = Paddle.new(T.RIGHT), 0
  while driven.z < 3 do
    hold(driven, { dir = DOWN }, DT)
    t = t + DT
  end
  local _, time = Paddle.drive(math.huge, 3, DT)
  T.near(time, t, 1e-9)
end

return tests
