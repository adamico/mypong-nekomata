-- A Catch while another Ball is in play, through a Session's step: what the other Ball and the Pick-ups do to the held one.

local Ball = require("src.ball")
local PickupSupport = require("tests.pickup_support")
local Random = require("src.random")
local Session = require("src.session")
local T = require("tests.support")

local DT, CYAN, ORANGE = T.DT, T.CYAN, T.ORANGE
local give, until_event, wait_on_net = PickupSupport.give, PickupSupport.until_event, PickupSupport.wait_on_net
local STILL = { dir = 0, fire = false }

local tests = {}

-- Steps `session` `count` times with `input` from cyan alone; returns the events.
local function play(session, input, count)
  local all = {}
  for _ = 1, count or 1 do
    for _, event in ipairs(session:step({ input, STILL }, DT)) do table.insert(all, event) end
  end
  return all
end

-- A Rally in which cyan holds a Catch 1 down from the middle of their Paddle, with `other` in play too, before it in the list or
-- `after` it, if there is one.
local function holding_with(other, after)
  local held = Ball.new({ x = -13, z = 1, vx = -7.5 })
  local session = PickupSupport.rally_with(held)
  give(session, CYAN, "magnet")
  until_event(session, "catch")
  if other then session.balls = after and { held, other } or { other, held } end
  return session, held
end

-- A Ball about to meet cyan's face, smashed fast enough to Stagger them.
local function staggering(session)
  session.rally.steps, session.rally.speed = 3, 18.75
  local ball = session.balls[1].catch and session.balls[2] or session.balls[1]
  ball.smashed = true
end

-- The events of `types` in `events`, each as its type and its Ball in turn.
local function what_happened(events, types)
  local found = {}
  for _, event in ipairs(events) do
    if types[event.type] then
      table.insert(found, event.type)
      table.insert(found, event.ball)
    end
  end
  return found
end

local RETURNS = { ["return"] = true, stagger = true, let_go = true }

tests["a player Staggered by the other Ball lets go of the held one at once, as a Plain Return"] = function()
  for _, after in ipairs({ false, true }) do
    local other = Ball.new({ x = -13, z = -1, vx = -18.75 })
    local session, held = holding_with(other, after)
    staggering(session)
    local events = play(session, STILL, 20)
    T.same_list(what_happened(events, RETURNS), { "return", other, "stagger", other, "let_go", held, "return", held })
    for _, event in ipairs(events) do
      if event.type == "return" then T.equal(event.kind, "plain") end
    end
    T.ok(session.paddles[CYAN].stroke:is_staggered())
    T.equal(held.vx, 18.75, "at the Rally's speed")
    T.near(held.vz, 5, 1e-9, "by its segment")
    T.equal(held.returned_by, CYAN)
    T.equal(session.rally.length, 2)
  end
end

tests["so does one Staggered in a Twist, upright again"] = function()
  local other = Ball.new({ x = -11, z = -1, vx = -18.75 })
  local session, held = holding_with(other)
  play(session, { dir = 1, fire = true })
  T.ok(session.paddles[CYAN].stroke:is_twisting())
  staggering(session)
  local events = play(session, { dir = 0, fire = true }, 25)
  T.same_list(what_happened(events, RETURNS), { "return", other, "stagger", other, "let_go", held, "return", held })
  T.equal(events[#events].kind, "plain")
  T.near(held.vz, 5, 1e-9)
end

tests["a Side touch that Staggers lets the held Ball go too"] = function()
  local other = Ball.new({ x = -14, z = -4, vx = -3, vz = 18 })
  local session, held = holding_with(other)
  staggering(session)
  local events = play(session, STILL, 20)
  T.same_list(what_happened(events, { side_touch = true, stagger = true, let_go = true, ["return"] = true }), {
    "side_touch", other, "stagger", other, "let_go", held, "return", held,
  })
end

tests["the opponent's Stagger leaves the Ball held"] = function()
  local other = Ball.new({ x = 13, z = -1, vx = 18.75 })
  local session, held = holding_with(other)
  staggering(session)
  T.same_list(what_happened(play(session, STILL, 20), RETURNS), { "return", other, "stagger", other })
  T.ok(held.catch)
end

-- The first event of `type`, and then the Return of the held Ball, still in play alone.
local function goes_out_while_held(session, held, type)
  local event = until_event(session, type)
  T.ok(event.ball ~= held)
  T.same_list(session.balls, { held })
  T.equal(session.phase, "rally")
  T.ok(held.catch, "still held")
  return event
end

tests["the other Ball is a Lost Ball past either player while one is held, which then plays on to the Miss"] = function()
  for _, after in ipairs({ false, true }) do
    for player, side in ipairs({ -1, 1 }) do
      local session, held = holding_with(Ball.new({ x = side * 15, z = 8, vx = side * 7.5 }), after)
      session.rally.length, session.rally.returns = 7, { 3, 4 }
      local event = goes_out_while_held(session, held, "lost_ball")
      T.equal(event.player, player)
      T.same_list(session.match:points(), player == CYAN and { 0, 50 } or { 50, 0 })
      T.equal(session.match.serves_left, 9)
      T.equal(until_event(session, "return").ball, held)
      held.z, held.vz = 8, 0
      local miss = until_event(session, "miss", 5)
      T.same_list({ miss.ball, miss.player }, { held, ORANGE })
      T.same_list(miss.earned, { 40, 20 })
      T.equal(session.match.serves_left, 8)
    end
  end
end

tests["a Ball just let go of collects a Split"] = function()
  local session, held = holding_with()
  play(session, { dir = 0, fire = true })
  T.equal(held.catch, nil)
  wait_on_net(session, "split", held.z + held.vz * 12.9 / held.vx)
  local split = until_event(session, "split")
  T.same_list({ split.ball, split.player }, { held, CYAN })
  T.same_list({ split.second.vx, split.second.vz }, { held.vx, -held.vz })
  T.equal(split.second.catch, nil)
  T.equal(#session.balls, 2)
end

tests["a Long Paddle collected while holding leaves the Ball where it's held, and it leaves from there"] = function()
  local other = Ball.new({ x = -1, vx = 7.5 })
  other.returned_by = CYAN
  local session, held = holding_with(other)
  wait_on_net(session, "long_paddle", 0)
  until_event(session, "pickup_collected")
  T.near(session.paddles[CYAN].half_h, 3.15, 1e-9)
  play(session, STILL)
  T.near(held.z, 1, 1e-9)
  play(session, { dir = 0, fire = true })
  T.equal(held.returned_by, CYAN)
  T.near(held.vz, 5, 1e-9)
  T.equal(until_event(session, "return").ball, other, "its own Paddle doesn't touch it again")
end

tests["a Long Paddle that ends while holding keeps the Ball on its face, until it's let go of"] = function()
  local held = Ball.new({ x = -13, z = 3.4, vx = -7.5 })
  local session = PickupSupport.rally_with(held)
  give(session, CYAN, "long_paddle")
  give(session, CYAN, "magnet")
  until_event(session, "catch")
  T.near(held.z, 3.4, 1e-9)
  session.pickups:end_effects(session)
  play(session, STILL)
  T.near(held.z, 2.5, 1e-9)
  play(session, { dir = 0, fire = true })
  T.near(math.deg(math.atan(held.vz, held.vx)), 60, 1e-9, "by the last segment, as steep as it gets")
end

tests["in the Playground, an end Wall that the other Ball meets ends the Long Paddle and takes the held Ball away"] = function()
  local session = Session.new({ kind = "playground", sides = { "player", "player" }, random = Random.new(1) })
  until_event(session, "served")
  local held, other = Ball.new({ x = -13, z = 1, vx = -7.5 }), Ball.new({ x = 14, z = 8, vx = 7.5 })
  session.balls = { held }
  give(session, CYAN, "long_paddle")
  give(session, CYAN, "magnet")
  until_event(session, "catch")
  session.balls = { held, other }
  local event = until_event(session, "end_wall")
  T.same_list({ event.ball, event.gone }, { other, held })
  T.same_list(session.balls, { other })
  T.near(session.paddles[CYAN].half_h, 2.1, 1e-9)
  for _, later in ipairs(play(session, { dir = 0, fire = true }, 20)) do T.ok(later.type ~= "let_go", "nothing left to let go of") end
end

return tests
