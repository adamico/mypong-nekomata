-- What a Long Paddle does, through a Session's step.

local Ball = require("src.ball")
local Flick = require("src.flick")
local PickupSupport = require("tests.pickup_support")
local T = require("tests.support")

local DT, CYAN, ORANGE = T.DT, T.CYAN, T.ORANGE
local rally_with, give, until_event = PickupSupport.rally_with, PickupSupport.give, PickupSupport.until_event

local LONG, USUAL = 3.15, 2.1 -- half a Paddle's length

local tests = {}

-- A Rally with a Ball about to meet `player`'s face `along` from the middle, where both Paddles are. `player` has a
-- Long Paddle, unless `without`.
local function at_the_face(player, along, without)
  local side = player == CYAN and -1 or 1
  local ball = Ball.new({ x = side * 12.5, z = along, vx = side * 7.5 })
  local session = rally_with(ball)
  if not without then give(session, player, "long_paddle") end
  return session, ball
end

tests["its collector's Paddle is half as long again until the Rally ends, and the other's stays as it is"] = function()
  for _, player in ipairs({ CYAN, ORANGE }) do
    local session, ball = at_the_face(player, 0)
    local mine, other = session.paddles[player], session.paddles[3 - player]
    T.near(mine.half_h, LONG, 1e-9)
    T.equal(other.half_h, USUAL)
    until_event(session, "return")
    T.near(mine.half_h, LONG, 1e-9, "after a Return")
    session.rally.returns = { 1, 1 }
    ball.x, ball.z, ball.vx, ball.vz = mine.side * 15, 8, mine.side * 7.5, 0
    until_event(session, "miss")
    T.equal(mine.half_h, USUAL, "after the Miss")
  end
end

tests["collecting one while having one changes nothing"] = function()
  local session = at_the_face(CYAN, 0)
  give(session, CYAN, "long_paddle")
  T.near(session.paddles[CYAN].half_h, LONG, 1e-9)
end

tests["it returns a Ball that would pass its usual end, as steeply as that end would"] = function()
  local session = at_the_face(CYAN, 3, true)
  T.ok(not pcall(until_event, session, "return", 0.5), "out of a usual Paddle's reach")
  local function steepness(along, without)
    local each, ball = at_the_face(CYAN, along, without)
    T.equal(until_event(each, "return").kind, "plain")
    return ball.vz
  end
  T.near(steepness(3), steepness(2, true), 1e-9, "off the end")
  T.near(steepness(1.2), steepness(0.8, true), 1e-9, "off the second segment from the middle")
end

tests["it Smashes and Blocks out to its ends"] = function()
  for kind, along in pairs({ smash = 2.6, block = -2.6 }) do
    local session, ball = at_the_face(CYAN, along)
    ball.vx = 0
    local twist, swing = { { dir = 1, fire = true }, PickupSupport.IDLE[2] }, PickupSupport.IDLE
    for _ = 1, 60 do session:step(twist, DT) end
    -- The Ball is beside that half's face as the Swing begins.
    local paddle = session.paddles[CYAN]
    ball.x, ball.z = paddle:from_local(0.82, along)
    ball.vx = -15
    local seen
    for _ = 1, 20 do
      for _, event in ipairs(session:step(swing, DT)) do
        if event.type == "return" then seen = event.kind end
      end
    end
    T.equal(seen, kind)
  end
end

tests["its end plays a Side touch"] = function()
  local session, ball = at_the_face(CYAN, 0)
  ball.x, ball.z, ball.vx, ball.vz = -14, 4.5, -3, -10
  local event = until_event(session, "side_touch")
  T.ok(event.first)
  T.near(event.z, LONG, 0.1)
end

tests["beside a Wall it's moved in to stay inside the Court, both ways"] = function()
  for _, wall in ipairs({ -1, 1 }) do
    local session = at_the_face(CYAN, 0, true)
    local paddle = session.paddles[CYAN]
    paddle.z = wall * 7.5
    give(session, CYAN, "long_paddle")
    T.near(paddle.z, wall * 6.45, 1e-9)
    for _ = 1, 30 do session:step({ { dir = wall, fire = false }, PickupSupport.IDLE[2] }, DT) end
    T.near(paddle.z, wall * 6.45, 1e-9, "pushed towards the Wall")
  end
end

-- A second Ball beside cyan's Paddle, past its face, as cyan collects one with the first.
local function grown_over(z, paddle_z)
  local first, second = Ball.new({ x = 2, vx = 7.5 }), Ball.new({ x = -13.8, z = z, vx = -7.5 })
  second.returned_by = ORANGE
  local session = rally_with(first, second)
  session.paddles[CYAN].z = paddle_z or 0
  give(session, CYAN, "long_paddle")
  return session, second
end

tests["a Paddle that grows over a Ball beside it doesn't touch it"] = function()
  for _, at in ipairs({ { 2.8, 0 }, { -2.8, 0 }, { 8.8, 6 } }) do
    local session, ball = grown_over(at[1], at[2])
    for _ = 1, 20 do
      for _, event in ipairs(session:step(PickupSupport.IDLE, DT)) do
        T.ok(event.type ~= "side_touch" and event.type ~= "return", event.type)
      end
    end
    T.same_list({ ball.z, ball.vx, ball.vz }, { at[1], -7.5, 0 }, "its flight")
    T.equal(session.rally.length, 0)
  end
end

tests["once clear of the Paddle that grew over it, the Ball meets it again"] = function()
  local session, ball = grown_over(2.8)
  for _ = 1, 20 do session:step(PickupSupport.IDLE, DT) end
  ball.x, ball.z, ball.vx, ball.vz = -14, 4.5, -3, -10
  T.ok(until_event(session, "side_touch").first)
end

tests["a mouse player past the Paddle's end gets it too, with no flick and no English from the change"] = function()
  local session = at_the_face(CYAN, 0, true)
  session.balls[1].vx = 0
  local flick, paddle = Flick.new(), session.paddles[CYAN]
  local function step()
    session:step(flick:inputs(session, { { dir = 0, fire = false, aim = 9 }, PickupSupport.IDLE[2] }), DT)
  end
  step()
  T.near(paddle.z, 7.5, 1e-9)
  give(session, CYAN, "long_paddle")
  for _ = 1, 3 do
    step()
    T.near(paddle.z, 6.45, 1e-9)
    T.near(paddle.vz, 0, 1e-9)
  end
end

return tests
