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

tests["upright a Paddle is not turned"] = function()
  T.equal(Paddle.new(T.LEFT):rot(), 0)
end

tests["wound up 3 steps a Paddle turns 0.553 rad, either way"] = function()
  T.near(Paddle.twist_angle(3), 0.5529, 1e-4)
  T.near(Paddle.twist_angle(-3), -0.5529, 1e-4)
  T.equal(Paddle.twist_angle(0), 0)
end

tests["a point goes into a Paddle's own frame and back unchanged"] = function()
  local paddle = Paddle.new(T.RIGHT)
  hold(paddle, { dir = DOWN }, 0.2)
  local lx, lz = paddle:to_local(14, paddle.z)
  T.equal(lx, 0)
  T.equal(lz, 0)
  lx, lz = paddle:to_local(paddle:from_local(-0.8, 1.5))
  T.near(lx, -0.8, 1e-12)
  T.near(lz, 1.5, 1e-12)
end

tests["each step first keeps where the Paddle was"] = function()
  local paddle = Paddle.new(T.LEFT)
  hold(paddle, { dir = DOWN }, 0.1)
  local z = paddle.z
  hold(paddle, { dir = DOWN }, DT)
  T.equal(paddle.prev_z, z)
  T.ok(paddle.z > z)
end

tests["hold keeps where the Paddle is now as where it was, for a step it is not stepped"] = function()
  local paddle = Paddle.new(T.RIGHT)
  hold(paddle, { dir = UP }, 0.2)
  paddle:hold()
  T.equal(paddle.prev_z, paddle.z)
  T.equal(paddle.prev_rot, paddle:rot())
end

tests["reset puts a Paddle back in the middle, still"] = function()
  local paddle = Paddle.new(T.LEFT)
  hold(paddle, { dir = DOWN }, 0.3)
  paddle:reset()
  T.same_list({ paddle.z, paddle.vz, paddle.prev_z, paddle.prev_rot, paddle:rot() }, { 0, 0, 0, 0, 0 })
end

tests["release leaves a Paddle where it is, stopped"] = function()
  local paddle = Paddle.new(T.RIGHT)
  hold(paddle, { dir = DOWN }, 0.3)
  local z = paddle.z
  T.ok(z > 1)
  paddle:release()
  T.same_list({ paddle.z, paddle.vz, paddle.prev_z, paddle.prev_rot, paddle:rot() }, { z, 0, z, 0, 0 })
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
