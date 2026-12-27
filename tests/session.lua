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

return tests
