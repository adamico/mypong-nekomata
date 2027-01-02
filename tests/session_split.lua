-- A Split and a Lost Ball through a Session's step: how the two Balls leave the Net, what each does to the Rally they
-- share, and what it costs to let one past. What's kept for each Ball is in tests/session_balls.lua.

local Ball = require("src.ball")
local PickupSupport = require("tests.pickup_support")
local Random = require("src.random")
local Session = require("src.session")
local T = require("tests.support")

local DT, CYAN, ORANGE = T.DT, T.CYAN, T.ORANGE
local IDLE, rally_with, until_event = PickupSupport.IDLE, PickupSupport.rally_with, PickupSupport.until_event

local tests = {}

-- A Ball about to fly through the middle of the Net, last returned by `player` and flying at `angle` degrees from straight across.
local function at_net(player, angle, way)
  way = way or (player == CYAN and 1 or -1)
  local ball = Ball.new({ x = -0.5 * way, vx = 7.5 * way, vz = 7.5 * math.tan(math.rad(angle)) })
  ball.returned_by = player
  return ball
end

-- A Rally in which that Ball has just been Split. Returns its `split` event too.
local function split(ball)
  local session = rally_with(ball)
  PickupSupport.wait_on_net(session, "split", 0)
  return session, until_event(session, "split")
end

-- A Ball about to leave past `player`, clear of their Paddle, `later` Court units after another one.
local function leaving(player, later)
  local side = player == CYAN and -1 or 1
  local ball = Ball.new({ x = side * (16 - (later or 0)), z = 8, vx = side * 7.5 })
  ball.returned_by = 3 - player
  return ball
end

local function angle_of(ball)
  return math.deg(math.atan(ball.vz, math.abs(ball.vx)))
end

tests["a Split sends a second Ball on beside the first, mirrored up or down, both at the opponent"] = function()
  for _, player in ipairs({ CYAN, ORANGE }) do
    for _, angle in ipairs({ 30, -45 }) do
      local first = at_net(player, angle)
      local session, event = split(first)
      T.equal(#session.balls, 2)
      local second = session.balls[2]
      T.same_list({ event.player, event.ball, event.second }, { player, first, second })
      T.same_list({ first.vx, second.vx }, { first.vx, first.vx }, "the speed across")
      T.equal(first.vx, player == CYAN and 7.5 or -7.5)
      T.near(angle_of(first), angle, 1e-9)
      T.near(angle_of(second), -angle, 1e-9)
      T.same_list({ second.x, second.z, second.returned_by }, { first.x, first.z, player })
    end
  end
end

tests["a Ball that flies nearly straight is Split at least 20 degrees apart"] = function()
  for _, case in ipairs({ { 0, 10 }, { 4, 10 }, { -4, -10 }, { 12, 12 } }) do
    local session = split(at_net(CYAN, case[1]))
    T.near(angle_of(session.balls[1]), case[2], 1e-9)
    T.near(angle_of(session.balls[2]), -case[2], 1e-9)
    T.equal(session.balls[1].vx, 7.5)
  end
end

tests["a Split on the way back from a Shield save still sends both Balls at its collector's opponent"] = function()
  local ball = at_net(ORANGE, 30, 1)
  ball.saved_by = CYAN
  local session = split(ball)
  for _, each in ipairs(session.balls) do
    T.equal(each.vx, -7.5)
    T.equal(each.saved_by, nil, "cyan's Paddle can return it")
  end
end

tests["both Balls of a Split keep the look of the one that was Split"] = function()
  for _, look in ipairs({ "smashed", "blocked" }) do
    local ball = at_net(CYAN, 30)
    ball[look] = true
    for _, each in ipairs(split(ball).balls) do T.equal(each[look], true, look) end
  end
end

tests["the two Balls fly through each other"] = function()
  local one, two = Ball.new({ x = -1, vx = 6 }), Ball.new({ x = 1, vx = -6 })
  local session = rally_with(one, two)
  for _ = 1, 40 do session:step(IDLE, DT) end
  T.near(one.x, 1, 1e-9)
  T.near(two.x, -1, 1e-9)
  T.same_list({ one.vz, two.vz }, { 0, 0 })
end

tests["a Smash on one Ball speeds the other up only from its next Return"] = function()
  local session = rally_with(Ball.new({ x = 12, z = 1, vx = 7.5 }), Ball.new({ x = 5, vx = 7.5 }))
  local smashed, other = session.balls[1], session.balls[2]
  for _ = 1, 30 do -- a full wind-up
    session:step({ IDLE[1], { dir = 1, fire = true } }, DT)
    smashed.x, other.x = 12.9, 5
  end
  T.equal(until_event(session, "return").kind, "smash")
  T.near(smashed.vx, -13.125, 1e-9)
  T.same_list({ smashed.smashed, other.smashed, other.vx }, { true, false, 7.5 })
  T.equal(until_event(session, "return").ball, other)
  T.near(other.vx, -13.125, 1e-9)
end

tests["a Ball smashed before the other's Smash still Staggers by its own speed, not the Rally's"] = function()
  for _, case in ipairs({ { 15, false }, { 18.75, true } }) do
    for _, place in ipairs({ { x = 13, z = 0, vz = 0 }, { x = 13.7, z = 3, vz = -18 } }) do -- its face, and its side
      local ball = Ball.new({ x = place.x, z = place.z, vx = case[1], vz = place.vz })
      ball.smashed = true
      local session = rally_with(ball, Ball.new({ x = 0, vx = 1 }))
      session.rally:set_steps(4)
      while session.rally.length == 0 do session:step(IDLE, DT) end
      T.equal(session.paddles[ORANGE].stroke:is_staggered(), case[2], ("at %g, from %g"):format(case[1], place.x))
    end
  end
end

tests["a Lost Ball pays the opponent 50 Points, and the Rally goes on with its Serve unused"] = function()
  for _, player in ipairs({ CYAN, ORANGE }) do
    local lost, other = leaving(player), Ball.new({ x = 0, vx = 1 })
    local session = rally_with(lost, other)
    session.rally.length, session.rally.returns = 7, { 4, 3 }
    session.serve_to = player == CYAN and 1 or -1
    lost.smashed = true
    local serve_to = session.serve_to
    local event = until_event(session, "lost_ball")
    local earned = player == CYAN and { 0, 50 } or { 50, 0 }
    T.same_list({ event.ball, event.player, event.side, event.z }, { lost, player, player == CYAN and -1 or 1, 8 })
    T.same_list(event.earned, earned)
    T.same_list(session.match:points(), earned)
    T.same_list(session.balls, { other })
    T.same_list({ session.phase, session.match.serves_left, session.serve_to, session.rally.length }, { "rally", 9, serve_to, 7 })
  end
end

tests["the last Ball out is a Miss for both Balls' Returns, and the next Serve goes to whoever Missed it"] = function()
  local session = rally_with(leaving(CYAN), leaving(ORANGE, 4))
  session.rally.length, session.rally.returns = 7, { 4, 3 }
  until_event(session, "lost_ball")
  local miss = until_event(session, "miss")
  T.same_list(miss.earned, { 40, 15 })
  T.same_list(session.match:points(), { 40, 65 })
  T.same_list({ session.phase, session.match.serves_left, session.serve_to }, { "out", 8, 1 })
end

tests["two Balls that leave in the same step are a Lost Ball and a Miss"] = function()
  local session = rally_with(leaving(ORANGE), leaving(ORANGE))
  session.rally.length, session.rally.returns = 1, { 1, 0 }
  local seen = {}
  for _ = 1, 60 do
    for _, event in ipairs(session:step(IDLE, DT)) do table.insert(seen, event.type) end
  end
  T.same_list(seen, { "lost_ball", "miss" })
  T.same_list(session.match:points(), { 60, 0 })
end

tests["what the players have lasts through a Lost Ball"] = function()
  local session = rally_with(leaving(CYAN), Ball.new({ x = 0, vx = 1 }))
  PickupSupport.give(session, ORANGE, "shield")
  until_event(session, "lost_ball")
  T.ok(session.pickups:has(ORANGE, "shield"))
end

tests["a Shield saves the first Ball to reach it, and the other is then a Lost Ball"] = function()
  local first, second = leaving(ORANGE, 1), leaving(ORANGE, 2)
  local session = rally_with(second, first)
  PickupSupport.give(session, ORANGE, "shield")
  T.equal(until_event(session, "shield_save").ball, first)
  T.equal(until_event(session, "lost_ball").ball, second)
  T.same_list(session.balls, { first })
end

tests["a Shield saves one of two Balls that reach it together"] = function()
  local session = rally_with(leaving(ORANGE, 1), leaving(ORANGE, 1))
  PickupSupport.give(session, ORANGE, "shield")
  local saved = until_event(session, "shield_save").ball
  T.ok(until_event(session, "lost_ball").ball ~= saved)
end

tests["a Pick-up that falls due with two Balls in play waits for the next Return after one is left"] = function()
  local lost, other = leaving(CYAN, 2), Ball.new({ x = 6, z = 0, vx = 7.5 })
  local session = rally_with(lost, other)
  session.rally.length = 6
  until_event(session, "lost_ball")
  T.equal(session.pickups.waiting, nil, "as the Ball is lost")
  local returned
  repeat
    for _, event in ipairs(session:step(IDLE, DT)) do
      if event.type == "return" then returned = true end
      if event.type == "pickup_appeared" then T.ok(returned, "before the Return") end
    end
  until returned
  T.ok(session.pickups.waiting, "at the Return")
end

tests["one that isn't due yet when a Ball is lost still comes at the sixth Return"] = function()
  local session = rally_with(leaving(CYAN), Ball.new({ x = 6, z = 0, vx = 7.5 }))
  session.rally.length = 5
  until_event(session, "lost_ball")
  until_event(session, "return")
  T.ok(session.pickups.waiting)
end

-- The Playground with no one at the Paddles, a Split just collected from the kind chosen.
local function split_in_playground()
  local session = Session.new({ kind = "playground", sides = { "empty", "empty" }, random = Random.new(1), pickup_random = Random.new(1) })
  until_event(session, "served")
  session:choose_pickup("split")
  session:step(IDLE, DT)
  session.pickups.waiting.z = 0
  session.balls = { at_net(CYAN, 30) }
  until_event(session, "split")
  return session
end

tests["in the Playground the first Ball to meet an end Wall stays, and the other goes"] = function()
  local session = split_in_playground()
  local first, second = session.balls[1], session.balls[2]
  second.x = second.x + 2
  local event = until_event(session, "end_wall")
  T.same_list({ event.ball, event.gone }, { second, first })
  T.same_list(session.balls, { second })
  T.equal(session.phase, "rally")
  T.equal(until_event(session, "end_wall", 6).gone, nil)
end

tests["in the Playground the Split chosen comes back once there is one Ball"] = function()
  local session = split_in_playground()
  for _, ball in ipairs(session.balls) do ball.vx = 0 end
  for _ = 1, 3 / DT do session:step(IDLE, DT) end
  T.equal(session.pickups.waiting, nil)
  session.balls[1].vx = 10
  until_event(session, "end_wall")
  T.equal(until_event(session, "pickup_appeared", 0.1).kind, "split")
end

return tests
