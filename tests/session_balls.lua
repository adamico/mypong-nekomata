-- What a Session keeps for each Ball and what they share, with a second one put in play by hand.

local Ball = require("src.ball")
local Random = require("src.random")
local Session = require("src.session")
local T = require("tests.support")

local DT, CYAN, ORANGE = T.DT, T.CYAN, T.ORANGE
local IDLE = { { dir = 0, fire = false }, { dir = 0, fire = false } }

local tests = {}

-- A Match between two players in its first Rally, both Paddles at the middle, with these Balls in play.
local function rally_with(...)
  local session = Session.new({ kind = "match", sides = { "player", "player" }, random = Random.new(1) })
  while session.phase ~= "rally" do session:step(IDLE, DT) end
  session.balls = { ... }
  return session
end

-- A Ball about to meet a player's face at its middle, and one flying where nothing is.
local function at_face(player)
  local side = player == CYAN and -1 or 1
  return Ball.new({ x = side * 13, vx = side * 7.5 })
end

local function in_the_open()
  return Ball.new({ x = 0, z = 3, vx = 1 })
end

-- Steps `session` until an event of `type`; returns it.
local function until_event(session, type)
  for _ = 1, 3 / DT do
    for _, event in ipairs(session:step(IDLE, DT)) do
      if event.type == type then return event end
    end
  end
  error("no " .. type, 2)
end

tests["a Return puts out the Fire look of its own Ball, and the other's burns on"] = function()
  local met, other = at_face(ORANGE), in_the_open()
  met.smashed, other.smashed = true, true
  T.equal(until_event(rally_with(other, met), "return").ball, met)
  T.equal(met.smashed, false)
  T.equal(other.smashed, true)
end

tests["a Return ends the slowness of its own Ball's Block, and the other stays slowed"] = function()
  local met, other = at_face(ORANGE), in_the_open()
  met.blocked, other.blocked = true, true
  until_event(rally_with(other, met), "return")
  T.equal(met.blocked, false)
  T.equal(other.blocked, true)
end

tests["only the Ball with the Fire look Staggers"] = function()
  for _, burns in ipairs({ true, false }) do
    local met, other = at_face(ORANGE), in_the_open()
    met.smashed, other.smashed = burns, not burns
    local session = rally_with(met, other)
    session.rally:set_steps(3)
    until_event(session, "return")
    T.equal(session.paddles[ORANGE].stroke:is_staggered(), burns)
  end
end

tests["each Ball knows the last player to return it, and a Serve no one"] = function()
  local served = rally_with()
  local right, left, open = at_face(ORANGE), at_face(CYAN), in_the_open()
  served.balls = { right, left, open }
  until_event(served, "return")
  T.equal(right.returned_by, ORANGE)
  T.equal(left.returned_by, CYAN)
  T.equal(open.returned_by, nil)
  T.equal(served.rally.length, 2, "they share the Rally length")
end

tests["a Side touch is a Return by its player, and an end Wall leaves the Ball returned by no one"] = function()
  local session = Session.new({ kind = "playground", sides = { "player", "player" }, random = Random.new(1) })
  while session.phase ~= "rally" do session:step(IDLE, DT) end
  local ball = Ball.new({ x = -14 - 0.79, vx = 0.1 })
  session.balls = { ball }
  T.equal(until_event(session, "side_touch").ball, ball)
  T.equal(ball.returned_by, CYAN)
  ball.x, ball.z, ball.vx = 14.5, 8, 10
  T.equal(until_event(session, "end_wall").ball, ball)
  T.equal(ball.returned_by, nil)
end

tests["two Balls against one Paddle are a Side touch each, counted once"] = function()
  local one, two = Ball.new({ x = -14 - 0.79, vx = 0.1 }), Ball.new({ x = -14 - 0.79, vx = 0.1 })
  local session, firsts = rally_with(one, two), {}
  for _ = 1, 10 do
    for _, event in ipairs(session:step(IDLE, DT)) do
      if event.type == "side_touch" and event.first then table.insert(firsts, event.ball) end
    end
  end
  T.same_list(firsts, { one, two })
  T.equal(session.rally.returns[CYAN], 2)
end

tests["every event about a Ball says which one"] = function()
  local session = Session.new({ kind = "match", sides = { "player", "player" }, random = Random.new(1) })
  T.equal(until_event(session, "ball_in").ball, session.balls[1])
  T.equal(until_event(session, "served").ball, session.balls[1])
  local ball = Ball.new({ x = 0, z = 9, vz = 10 })
  session.balls = { in_the_open(), ball }
  T.equal(until_event(session, "wall").ball, ball)
  ball = at_face(ORANGE)
  ball.smashed = true
  session.balls = { in_the_open(), ball }
  session.rally:set_steps(3)
  T.equal(until_event(session, "stagger").ball, ball)
  ball = Ball.new({ x = 14, z = 8, vx = 20 })
  ball.smashed = true
  session.balls = { ball }
  T.equal(until_event(session, "miss").ball, ball)
  T.equal(ball.smashed, false, "its Fire look ends as it leaves")
end

tests["a Ball that leaves with no Return is an Ace's"] = function()
  local ball = Ball.new({ x = 14, z = 8, vx = 20 })
  T.equal(until_event(rally_with(ball), "ace").ball, ball)
end

tests["both Balls blend from where they were, also in a Smash's hitstop"] = function()
  local one, two = Ball.new({ x = 1, vx = 6 }), Ball.new({ x = -1, vx = -6 })
  local session = rally_with(one, two)
  session:step(IDLE, DT)
  T.same_list({ one.prev_x, two.prev_x }, { 1, -1 })
  session.hitstop = 2 * DT
  session:step(IDLE, DT)
  T.same_list({ one.prev_x, two.prev_x }, { one.x, two.x })
end

return tests
