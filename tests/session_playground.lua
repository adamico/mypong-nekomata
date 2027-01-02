-- A Session's rules in the Playground: end Walls, a speed set by hand and sides that change hands.

local Random = require("src.random")
local Session = require("src.session")
local T = require("tests.support")

local DT = T.DT
local CYAN, ORANGE = T.CYAN, T.ORANGE
local IDLE = { dir = 0, fire = false }

local tests = {}

-- A source of random numbers that gives these in turn, then 0.5 for ever.
local function numbers(...)
  local list, i = { ... }, 0
  return function()
    i = i + 1
    return list[i] or 0.5
  end
end

local function playground(cyan, orange, random)
  return Session.new({ kind = "playground", sides = { cyan, orange }, random = random or numbers(), pickup_random = Random.new(1) })
end

-- Steps `session` until an event of `type`; returns it, how long it took and the events' types so far.
local function until_event(session, type, inputs)
  local seen, t = {}, 0
  while t < 20 do
    t = t + DT
    for _, event in ipairs(session:step(inputs or { IDLE, IDLE }, DT)) do
      table.insert(seen, event.type)
      if event.type == type then return event, t, seen end
    end
  end
  error("no " .. type, 2)
end

tests["the Playground has no Points or Serves left to wait for: the Paddles, the Ball, then a Serve"] = function()
  local session = playground("player", "cpu")
  T.equal(session.match, nil)
  local _, t, seen = until_event(session, "served")
  T.same_list(seen, { "paddles_in", "ball_in", "served" })
  T.near(t, 1.45, 2 * DT)
end

tests["a Ball no one meets goes from end Wall to end Wall, and nothing ever finishes"] = function()
  local session = playground("empty", "empty")
  local seen = {}
  for _ = 1, 120 / DT do
    for _, event in ipairs(session:step({ IDLE, IDLE }, DT)) do seen[event.type] = (seen[event.type] or 0) + 1 end
  end
  T.ok(seen.end_wall > 20, "end Walls")
  T.equal(seen.served, 1, "Serves")
  for _, never in ipairs({ "ace", "miss", "finished", "extra_serve", "return", "side_touch" }) do
    T.equal(seen[never], nil, never)
  end
end

tests["serving again goes to the only player, whichever side that is"] = function()
  for _, case in ipairs({
    { "player", "cpu", T.LEFT }, { "player", "empty", T.LEFT }, { "cpu", "player", T.RIGHT }, { "empty", "player", T.RIGHT },
  }) do
    local session = playground(case[1], case[2])
    until_event(session, "served")
    session:serve_again()
    local served, waited = until_event(session, "served")
    T.equal(served.side, case[3], case[1] .. " against " .. case[2])
    T.near(waited, 0.35, 2 * DT)
  end
end

tests["with two players or none, serving again goes to either side"] = function()
  for _, who in ipairs({ "player", "cpu", "empty" }) do
    for _, case in ipairs({ { 0.49, T.LEFT }, { 0.5, T.RIGHT } }) do
      -- The first three are the first Serve's: its pattern and its angle.
      local session = playground(who, who, numbers(0, 0.5, 0.5, case[1], 0.99))
      until_event(session, "served")
      session:serve_again()
      T.equal(session.backdrop_pattern, 4, "the side is drawn before the Backdrop pattern")
      T.equal(until_event(session, "served").side, case[2], who)
    end
  end
end

tests["serving again starts from the centre at a Serve's speed, with a new Rally"] = function()
  local session = playground("player", "empty")
  until_event(session, "served")
  session:set_steps(4)
  until_event(session, "return")
  session:serve_again()
  T.same_list({ session.balls[1].x, session.balls[1].prev_x, session.balls[1].vx, session.rally.length }, { 0, 0, 0, 0 })
  until_event(session, "served")
  T.equal(math.abs(session.balls[1].vx), 7.5)
end

tests["the speed set by hand is the Ball's at once, whichever way it flies, and stays after an end Wall"] = function()
  local session = playground("player", "empty")
  until_event(session, "served")
  local along = session.balls[1].vz
  session:set_steps(2)
  T.same_list({ session.balls[1].vx, session.balls[1].vz }, { -15, along })
  until_event(session, "return")
  session:set_steps(1)
  T.equal(session.balls[1].vx, 11.25)
  until_event(session, "end_wall")
  T.equal(session.balls[1].vx, -11.25)
end

tests["a Ball waiting to be served stays put as its speed is set, and leaves at that speed"] = function()
  local session = playground("player", "empty")
  session:set_steps(2)
  T.equal(session.balls[1].vx, 0)
  until_event(session, "served")
  T.equal(session.balls[1].vx, -15)
end

tests["a Blocked Ball keeps its slowness when the speed is set, until it meets a Paddle or an end Wall"] = function()
  local session = playground("player", "empty")
  until_event(session, "served")
  session.balls[1].blocked = true
  session:set_steps(4)
  T.equal(session.balls[1].vx, -7.5)
  until_event(session, "return")
  T.equal(session.balls[1].vx, 22.5)
end

tests["the speed set by hand stays between a Serve's and 20 Speed steps above it"] = function()
  local session = playground("player", "empty")
  session:set_steps(-1)
  T.equal(session.rally.speed, 7.5)
  session:set_steps(21)
  T.equal(session.rally.speed, 82.5)
end

tests["changing who plays a side leaves the list the Session was given as it was"] = function()
  local sides = { "player", "cpu" }
  local session = Session.new({ kind = "playground", sides = sides, random = numbers(), pickup_random = Random.new(1) })
  session:change_hands(CYAN, "empty")
  T.same_list(session.sides, { "empty", "cpu" })
  T.same_list(sides, { "player", "cpu" })
end

tests["a Paddle that changes hands stops upright where it is, and waits for a fresh press of Fire"] = function()
  local session = playground("player", "player")
  until_event(session, "paddles_in")
  for _ = 1, 20 do session:step({ { dir = 1, fire = false }, IDLE }, DT) end
  local held = { dir = 1, fire = true }
  for _ = 1, 10 do session:step({ held, IDLE }, DT) end
  local paddle = session.paddles[CYAN]
  local z = paddle.z
  T.ok(paddle.stroke:is_twisting(), "a Twist")
  session:change_hands(CYAN, "cpu")
  T.ok(paddle.stroke:is_upright(), "upright")
  T.same_list({ paddle.z, paddle.vz, paddle:rot() }, { z, 0, 0 })
  session:step({ held, IDLE }, DT)
  T.ok(paddle.stroke:is_upright(), "Fire was held from before")
end

tests["an empty side's Paddle neither moves nor touches the Ball, and comes back where it was"] = function()
  local session = playground("player", "empty")
  until_event(session, "served")
  local ball = session.balls[1]
  ball.x, ball.z, ball.vx, ball.vz = 12, 0, 10, 0 -- straight at orange's Paddle
  local _, _, seen = until_event(session, "end_wall", { IDLE, { dir = 1, fire = false } })
  T.same_list(seen, { "end_wall" })
  T.equal(session.paddles[ORANGE].z, 0)
  session:change_hands(ORANGE, "player")
  session:step({ IDLE, { dir = 1, fire = false } }, DT)
  T.ok(session.paddles[ORANGE].z > 0, "it moves again")
  ball.x, ball.z, ball.vx, ball.vz = 12, 0, 10, 0
  _, _, seen = until_event(session, "return")
  T.same_list(seen, { "return" })
end

-- Holds the Ball against the back of cyan's Paddle for `steps`, and counts what that gives.
local function rest_on_cyan(session, steps)
  local touches, firsts = 0, 0
  for _ = 1, steps do
    local ball, paddle = session.balls[1], session.paddles[CYAN]
    ball.x, ball.z, ball.vx, ball.vz = -14 - 0.79, paddle.z, 0.1, 0
    for _, event in ipairs(session:step({ IDLE, IDLE }, DT)) do
      if event.type == "side_touch" then
        touches = touches + 1
        if event.first then firsts = firsts + 1 end
      end
    end
  end
  return touches, firsts
end

tests["a Ball resting against a Paddle that changes hands stays one Side touch"] = function()
  local session = playground("player", "cpu")
  until_event(session, "served")
  local touches, firsts = rest_on_cyan(session, 3)
  T.same_list({ touches, firsts }, { 3, 1 })
  session:change_hands(CYAN, "cpu")
  touches, firsts = rest_on_cyan(session, 3)
  T.same_list({ touches, firsts }, { 3, 0 })
  T.equal(session.rally.length, 1, "Returns")
end

tests["only the Playground can be served again, sped up by hand, change hands or have its Pick-up chosen"] = function()
  local match = Session.new({ kind = "match", sides = { "player", "cpu" }, random = numbers(), pickup_random = Random.new(1) })
  for name, call in pairs({
    serve_again = function() match:serve_again() end,
    set_steps = function() match:set_steps(3) end,
    change_hands = function() match:change_hands(CYAN, "cpu") end,
    choose_pickup = function() match:choose_pickup("shield") end,
  }) do
    T.ok(not pcall(call), name .. " in a Match")
  end
  T.same_list({ match.rally.steps, match.sides[CYAN] }, { 0, "player" })
end

return tests
