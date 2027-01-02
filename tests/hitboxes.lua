-- That the hitboxes drawn are the shapes the Court's collisions use.

local Ball = require("src.ball")
local Court = require("src.court")
local Hitboxes = require("src.hitboxes")
local Paddle = require("src.paddle")
local PickupSupport = require("tests.pickup_support")
local Rally = require("src.rally")
local T = require("tests.support")

local BALL_R = 0.4
local tests = {}

-- A Paddle of `side` wound up `steps` Twist steps with its face to `face`, away from the middle.
-- `half_h` is half its length, a new one's unless given.
local function turned(side, face, steps, half_h)
  local paddle = Paddle.new(side)
  if half_h then paddle:resize(half_h) end
  paddle.z = 2
  paddle:step({ dir = 0, fire = false }, T.DT)
  for _ = 1, steps * 10 do paddle:step({ dir = face, fire = true }, T.DT) end
  paddle:hold()
  return paddle
end

local function paddles()
  local all = {}
  for _, side in ipairs({ T.LEFT, T.RIGHT }) do
    table.insert(all, turned(side, 1, 0))
    table.insert(all, turned(side, 1, 0, 3.15))
    for _, face in ipairs({ -1, 1 }) do
      table.insert(all, turned(side, face, 1))
      table.insert(all, turned(side, face, 3))
      table.insert(all, turned(side, face, 3, 3.15))
    end
  end
  return all
end

-- What a Ball there, going that way, gives against `paddle` in one step: an event's type, or nil.
local function met(paddle, ball)
  local event = Court.new(Rally.new()):step(ball, { paddle }, T.DT)[1]
  return event and event.type
end

tests["a Ball touches a Paddle's body where its circle crosses the body's outline, however it's turned"] = function()
  for _, paddle in ipairs(paddles()) do
    local body, checked = Hitboxes.body(paddle), 0
    for i, point in ipairs(body) do
      local before, after = body[(i - 2) % #body + 1], body[i % #body + 1]
      -- Straight out of the outline at this point, which goes round the body.
      local out_x, out_z = after.z - before.z, before.x - after.x
      local length = math.sqrt(out_x ^ 2 + out_z ^ 2)
      out_x, out_z = out_x / length, out_z / length
      if (point.x - paddle.side * 14) * out_x + (point.z - paddle.z) * out_z < 0 then out_x, out_z = -out_x, -out_z end
      if out_x * paddle.side > 0.1 then -- its back: a Ball in front meets the face first
        local function ball(apart)
          return Ball.new({ x = point.x + out_x * apart, z = point.z + out_z * apart, vx = -out_x * 0.1, vz = -out_z * 0.1 })
        end
        T.equal(met(paddle, ball(BALL_R - 0.02)), "side_touch", "just inside, at point " .. i)
        T.equal(met(paddle, ball(BALL_R + 0.02)), nil, "just outside, at point " .. i)
        checked = checked + 1
      end
    end
    T.ok(checked > 8, "points checked: " .. checked)
  end
end

tests["a Ball meets a Paddle's face anywhere along its line and nowhere past it, however it's turned"] = function()
  for _, paddle in ipairs(paddles()) do
    for _, half in ipairs(Hitboxes.face(paddle)) do
      local along_x, along_z = half.to.x - half.from.x, half.to.z - half.from.z
      for _, case in ipairs({ { 0.02, true }, { 0.5, true }, { 0.98, true }, { 1.02, false } }) do
        local at, meets = case[1], case[2]
        -- The Ball's leading edge crosses the line there, straight into the face.
        local length = math.sqrt(along_x ^ 2 + along_z ^ 2)
        local in_x, in_z = along_z / length, -along_x / length
        if in_x * paddle.side < 0 then in_x, in_z = -in_x, -in_z end
        local x, z = half.from.x + along_x * at, half.from.z + along_z * at
        local ball = Ball.new({ x = x - in_x * (BALL_R + 0.02), z = z - in_z * (BALL_R + 0.02), vx = in_x * 6, vz = in_z * 6 })
        T.equal(met(paddle, ball) == "return", meets, ("a Return %g of the way along"):format(at))
      end
    end
  end
end

tests["the hitboxes reach as far as the Paddle they're drawn over"] = function()
  local paddle = Paddle.new(T.LEFT)
  paddle:resize(3.15)
  local bottom = 0
  for _, point in ipairs(Hitboxes.body(paddle)) do bottom = math.max(bottom, point.z) end
  T.near(bottom, 3.15, 1e-9, "its body's end")
  T.near(Hitboxes.face(paddle)[2].to.z, 3.55, 1e-9, "its face's, a Ball's radius further")
end

tests["a turned Paddle's Backward half is told from its Forward half, and an upright one's halves are alike"] = function()
  local function backward(paddle)
    local list = {}
    for i, half in ipairs(Hitboxes.face(paddle)) do list[i] = half.forward and "forward" or "backward" end
    return table.concat(list, " ")
  end
  T.equal(backward(turned(T.LEFT, -1, 2)), "backward forward", "its face turned up")
  T.equal(backward(turned(T.LEFT, 1, 2)), "forward backward", "its face turned down")
  T.equal(backward(turned(T.LEFT, 1, 0)), "backward backward", "upright")
end

tests["the hitboxes show the Pick-up waiting and each Shield, where the Ball touches them"] = function()
  local session = PickupSupport.rally_with(Ball.new({ x = 5 }))
  PickupSupport.give(session, T.ORANGE, "shield")
  PickupSupport.wait_on_net(session, "shield", 2)
  local circles, lines, real = {}, {}, gfx
  gfx = {
    circ = function(x, y, r) circles[("%g %g %g"):format(x, y, r)] = true end,
    line = function(x1, _, x2) lines[("%g %g"):format(x1, x2)] = true end,
  }
  local ok, message = pcall(Hitboxes.draw, session)
  gfx = real
  if not ok then error(message, 0) end
  T.ok(circles["240 159 14.4"], "the Pick-up")
  T.ok(lines["432 432"], "orange's Shield")
  T.ok(not lines["48 48"], "cyan has none")
end

return tests
