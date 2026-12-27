local Session = require("src.session")
local T = require("tests.support")

local DT = T.DT
local IDLE = { dir = 0, fire = false }

local tests = {}

-- A source of random numbers that gives these in turn, over and over.
local function numbers(...)
  local list, i = { ... }, 0
  return function()
    i = i % #list + 1
    return list[i]
  end
end

-- Steps `session` until an event of `type` or `seconds` run out; returns that event and how long it took.
local function until_event(session, type, seconds, inputs)
  local t = 0
  while t < seconds do
    t = t + DT
    for _, event in ipairs(session:step(inputs or { IDLE, IDLE }, DT)) do
      if event.type == type then return event, t end
    end
  end
  error("no " .. type .. " in " .. seconds .. " seconds", 2)
end

-- Both Paddles held at the top end, out of the way of a Serve that goes down.
local TOP = { { dir = -1, fire = false }, { dir = -1, fire = false } }

tests["the Ball waits a second at the centre, then is served"] = function()
  local session = Session.new({ random = numbers(0.5) })
  local _, waited = until_event(session, "served", 2)
  T.near(waited, 1, 2 * DT)
  T.equal(session.ball.x, 0)
  T.equal(session.ball.z, 0)
  T.equal(math.abs(session.ball.vx), 7.5)
end

tests["a Serve leaves up or down the Court, between 0.6 and 3.7 along it"] = function()
  for _, case in ipairs({ { 0, 0, -0.6 }, { 0, 0.9, 0.6 }, { 1, 0, -3.7 }, { 1, 0.9, 3.7 } }) do
    local session = Session.new({ random = numbers(case[1], case[2]) })
    until_event(session, "served", 2)
    T.near(session.ball.vz, case[3], 1e-9)
  end
end

tests["a Ball that leaves the Court is served again, towards the side it left by"] = function()
  local session = Session.new({ random = numbers(0.5, 0.9) })
  until_event(session, "served", 2)
  local first = until_event(session, "left", 5, TOP)
  local _, waited = until_event(session, "served", 5, TOP)
  T.near(waited, 1.8, 3 * DT)
  T.equal(session.ball.vx, first.side * 7.5)
  T.equal(session.rally.length, 0)
end

tests["two players can keep a Rally going"] = function()
  local session = Session.new({ random = numbers(0.5) })
  local returns = 0
  for _ = 1, 60 / DT do
    local inputs = {}
    for i, paddle in ipairs(session.paddles) do
      local off = session.ball.z - paddle.z
      inputs[i] = { dir = math.abs(off) < 0.3 and 0 or off > 0 and 1 or -1, fire = false }
    end
    for _, event in ipairs(session:step(inputs, DT)) do
      if event.type == "return" then returns = returns + 1 end
      T.ok(event.type ~= "left", "the Ball left the Court")
    end
  end
  T.ok(returns > 10, returns .. " Returns")
  T.equal(session.rally.length, returns)
end

tests["the Paddles move while the Ball waits to be served"] = function()
  local session = Session.new({ random = numbers(0.5) })
  for _ = 1, 30 do session:step(TOP, DT) end
  T.ok(session.paddles[1].z < -1)
  T.ok(session.paddles[2].z < -1)
end

tests["each step keeps where the Ball was, and a new Serve doesn't drag it back from where it left"] = function()
  local session = Session.new({ random = numbers(0.5, 0.9) })
  until_event(session, "served", 2)
  session:step(TOP, DT)
  local x = session.ball.x
  session:step(TOP, DT)
  T.equal(session.ball.prev_x, x)
  until_event(session, "left", 5, TOP)
  while session.phase == "out" do session:step(TOP, DT) end
  T.equal(session.ball.prev_x, 0)
  T.equal(session.ball.x, 0)
end

tests["a Twist, each step it winds up and its Swing are reported, with the Paddle"] = function()
  local session = Session.new({ random = numbers(0.5) })
  local seen = {}
  local function step(fire, times)
    for _ = 1, times do
      for _, event in ipairs(session:step({ IDLE, { dir = -1, fire = fire } }, DT)) do
        T.equal(event.paddle, session.paddles[T.ORANGE])
        table.insert(seen, event.type .. (event.step or ""))
      end
    end
  end
  step(false, 1)
  step(true, 40)
  step(false, 1)
  T.same_list(seen, { "twist", "wind_up2", "wind_up3", "swing" })
end

-- Plays cyan's Smash of a Serve down the Court at full wind-up: it waits where the Serve's
-- Backward half will be, and lets go just before the Ball arrives.
local function smash_serve(session)
  until_event(session, "served", 2)
  local cyan, ball = session.paddles[T.CYAN], session.ball
  while cyan.z < 2.4 do session:step({ { dir = 1, fire = false }, IDLE }, DT) end
  for _ = 1, 240 do
    local let_go = ball.x < -12.7
    for _, event in ipairs(session:step({ { dir = 1, fire = not let_go }, IDLE }, DT)) do
      if event.type == "return" then return event end
    end
  end
  error("the Serve met no Paddle", 2)
end

tests["a Smash freezes play for its hitstop, then play goes on"] = function()
  local session = Session.new({ random = numbers(0.5) })
  T.equal(smash_serve(session).kind, "smash")
  local ball, cyan, orange = session.ball, session.paddles[1], session.paddles[2]
  local x, z, rot, orange_z = ball.x, ball.z, cyan:rot(), orange.z
  local frozen = 0
  while true do
    local events = session:step({ IDLE, { dir = -1, fire = false } }, DT)
    if ball.x ~= x then break end
    frozen = frozen + 1
    T.equal(#events, 0)
    T.same_list({ ball.z, ball.prev_x, ball.prev_z }, { z, x, z }, "the Ball")
    T.same_list({ cyan:rot(), cyan.prev_rot, orange.z }, { rot, rot, orange_z }, "the Paddles")
  end
  T.equal(frozen, 4, "steps in 0.03 seconds")
  T.ok(orange.z < orange_z, "the Paddles move again too")
  T.ok(cyan:rot() ~= rot, "the Swing goes on")
end

return tests
