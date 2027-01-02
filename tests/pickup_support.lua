-- What the tests of Pick-ups share: a Rally with Balls put in play by hand, and Pick-ups placed or given by hand.

local Random = require("src.random")
local Session = require("src.session")
local T = require("tests.support")

local PickupSupport = {}

local STILL = { dir = 0, fire = false }
PickupSupport.IDLE = { STILL, STILL }

-- A Match between two players in its first Rally, both Paddles at the middle, with these Balls in play.
function PickupSupport.rally_with(...)
  local session = Session.new({ kind = "match", sides = { "player", "player" }, random = Random.new(1), pickup_random = Random.new(1) })
  while session.phase ~= "rally" do session:step(PickupSupport.IDLE, T.DT) end
  session.balls = { ... }
  return session
end

-- Has one of `kind` wait on the Net at `z`.
function PickupSupport.wait_on_net(session, kind, z)
  session.pickups:place(kind, {})
  session.pickups.waiting.z = z
end

-- Has `player` collect one of `kind` with the first Ball, which then goes on from where it was.
function PickupSupport.give(session, player, kind)
  local ball = session.balls[1]
  local was = { x = ball.x, z = ball.z, prev_x = ball.prev_x, prev_z = ball.prev_z, returned_by = ball.returned_by }
  PickupSupport.wait_on_net(session, kind, 0)
  ball.x, ball.z, ball.prev_x, ball.prev_z, ball.returned_by = 0, 0, 0, 0, player
  session.pickups:step(session, {})
  ball.returned_by = nil
  for field, value in pairs(was) do ball[field] = value end
end

-- Both players' inputs as they go after the first Ball.
function PickupSupport.follow(session)
  local inputs = {}
  for player, paddle in ipairs(session.paddles) do
    local off = session.balls[1].z - paddle.z
    inputs[player] = { dir = math.abs(off) > 0.3 and (off > 0 and 1 or -1) or 0, fire = false }
  end
  return inputs
end

-- Steps `session` `count` times, once unless given, with `input` from `player` alone; returns the events.
function PickupSupport.play(session, player, input, count)
  local inputs, all = { STILL, STILL }, {}
  inputs[player] = input
  for _ = 1, count or 1 do
    for _, event in ipairs(session:step(inputs, T.DT)) do table.insert(all, event) end
  end
  return all
end

-- Steps `session` with no one at the keys until an event of `type`, for `seconds` at most (3 unless given); returns it.
function PickupSupport.until_event(session, type, seconds)
  for _ = 1, (seconds or 3) / T.DT do
    for _, event in ipairs(session:step(PickupSupport.IDLE, T.DT)) do
      if event.type == type then return event end
    end
  end
  error("no " .. type, 2)
end

return PickupSupport
