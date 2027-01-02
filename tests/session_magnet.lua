-- A Magnet and its Catch through a Session's step: what's caught, how it's carried and every way it's let go of.

local Ball = require("src.ball")
local PickupSupport = require("tests.pickup_support")
local Random = require("src.random")
local Session = require("src.session")
local T = require("tests.support")

local DT, CYAN, ORANGE = T.DT, T.CYAN, T.ORANGE
local IDLE = PickupSupport.IDLE
local rally_with, until_event, give = PickupSupport.rally_with, PickupSupport.until_event, PickupSupport.give
local play = PickupSupport.play
local STILL, FIRE = { dir = 0, fire = false }, { dir = 0, fire = true }
local UP, DOWN = { dir = -1, fire = false }, { dir = 1, fire = false }
local TWIST_UP, TWIST_DOWN = { dir = -1, fire = true }, { dir = 1, fire = true }

local tests = {}

-- A Ball about to meet a player's face, `z` from its middle while the Paddle is at the middle.
local function at_face(player, z)
  local side = player == CYAN and -1 or 1
  return Ball.new({ x = side * 13, z = z or 0, vx = side * 7.5 })
end

local function types(events) return T.pluck(events, "type") end

-- The one event of `type` in `events`.
local function only(events, type)
  local found
  for _, event in ipairs(events) do
    if event.type == type then
      T.ok(not found, "only one " .. type)
      found = event
    end
  end
  return found or error("no " .. type, 2)
end

-- A Rally in which `player`, whose Paddle is at `paddle_z`, holds a Catch `z` from its middle.
local function holding(player, z, paddle_z)
  local ball = at_face(player, (z or 0) + (paddle_z or 0))
  local session = rally_with(ball)
  session.paddles[player].z = paddle_z or 0
  give(session, player, "magnet")
  until_event(session, "catch")
  return session, ball
end

-- Where a Ball is on a Paddle: from its middle along the face, and how far off its face its edge is.
local function on_face(ball, paddle)
  local across, along = paddle:to_local(ball.x, ball.z)
  return along, -across * paddle.side - 0.8
end

tests["the next Plain Return is caught where the Ball touched, and uses the Magnet up"] = function()
  for _, player in ipairs({ CYAN, ORANGE }) do
    local ball = at_face(player, 1.3)
    local session = rally_with(ball)
    give(session, player, "magnet")
    T.ok(session.pickups:has(player, "magnet"))
    local event = until_event(session, "catch")
    T.equal(event.ball, ball)
    T.equal(event.paddle, session.paddles[player])
    T.near(ball.z, 1.3, 1e-9)
    T.equal(session.pickups:has(player, "magnet"), false)
    T.equal(session.rally.length, 0, "no Return before it leaves")
    local x = ball.x
    play(session, player, STILL, 30)
    T.same_list({ ball.x, ball.z }, { x, 1.3 }, "it stays")
  end
end

tests["a player without the Magnet returns the Ball as ever"] = function()
  local session = rally_with(at_face(ORANGE))
  give(session, CYAN, "magnet")
  until_event(session, "return")
  T.ok(session.pickups:has(CYAN, "magnet"))
end

tests["whatever the opponent played is caught, and its look ends"] = function()
  for _, look in ipairs({ "smashed", "blocked" }) do
    local ball = at_face(CYAN)
    ball[look], ball.vz = true, 9
    local session = rally_with(ball)
    give(session, CYAN, "magnet")
    until_event(session, "catch")
    T.equal(ball[look], false)
  end
end

tests["a Paddle held in a Twist catches too"] = function()
  local ball = at_face(CYAN, 1)
  local session = rally_with(ball)
  give(session, CYAN, "magnet")
  only(play(session, CYAN, TWIST_DOWN, 30), "catch")
  T.ok(session.paddles[CYAN].stroke:is_twisting())
  local _, gap = on_face(ball, session.paddles[CYAN])
  T.near(gap, 0, 1e-9)
end

tests["the player's own Smash or Block isn't caught, and the Magnet is kept"] = function()
  -- The Backward half leans away from the Net, so the Ball meets it later: Fire is let go of just before, `at`.
  for kind, case in pairs({ smash = { z = 1, at = -13.2 }, block = { z = -0.3, at = -12.7 } }) do
    local ball = at_face(CYAN, case.z)
    ball.x = -11.5
    local session = rally_with(ball)
    give(session, CYAN, "magnet")
    play(session, CYAN, TWIST_DOWN, 10)
    local hit
    for _ = 1, 30 do
      for _, event in ipairs(play(session, CYAN, ball.x < case.at and STILL or FIRE)) do
        T.ok(event.type ~= "catch", "no Catch")
        if event.type == "return" then hit = event end
      end
      if hit then break end
    end
    T.equal(hit and hit.kind, kind)
    T.ok(session.pickups:has(CYAN, "magnet"), "kept after a " .. kind)
  end
end

tests["the player's own Side touch isn't caught, and the Magnet is kept"] = function()
  local session = rally_with(Ball.new({ x = -14 - 0.79, vx = 0.1 }))
  give(session, CYAN, "magnet")
  until_event(session, "side_touch")
  T.ok(session.pickups:has(CYAN, "magnet"))
end

tests["a Smash that Staggers isn't caught, and the Magnet is kept"] = function()
  local ball = at_face(CYAN)
  ball.smashed, ball.vx = true, -18.75
  local session = rally_with(ball)
  session.rally:set_steps(3)
  give(session, CYAN, "magnet")
  local events = play(session, CYAN, STILL, 20)
  T.same_list(types(events), { "return", "stagger" })
  T.ok(session.paddles[CYAN].stroke:is_staggered())
  T.ok(session.pickups:has(CYAN, "magnet"))
end

tests["a Smash too slow to Stagger is caught, however fast the Rally is by then"] = function()
  local ball = at_face(CYAN)
  ball.smashed, ball.vx = true, -15
  local session = rally_with(ball)
  session.rally:set_steps(4)
  give(session, CYAN, "magnet")
  T.same_list(types(play(session, CYAN, STILL, 20)), { "catch" })
end

tests["the held Ball moves with the Paddle"] = function()
  local session, ball = holding(ORANGE, -1.5)
  play(session, ORANGE, DOWN, 30)
  local paddle = session.paddles[ORANGE]
  T.ok(paddle.z > 2, "it moved")
  T.near(ball.z, paddle.z - 1.5, 1e-9)
end

tests["the held Ball turns with the Paddle, and stays on its face"] = function()
  for _, player in ipairs({ CYAN, ORANGE }) do
    for _, twist in ipairs({ TWIST_UP, TWIST_DOWN }) do
      local session, ball = holding(player, 1.5)
      local z = ball.z
      play(session, player, twist, 40)
      local along, gap = on_face(ball, session.paddles[player])
      T.near(along, 1.5, 1e-9)
      T.near(gap, 0, 1e-9)
      T.ok(math.abs(ball.z - z) > 0.1, "it turned")
    end
  end
end

tests["the held Ball never goes through a Wall: it slides along the face, and back"] = function()
  for way, input in pairs({ [-1] = UP, [1] = DOWN }) do
    local session, ball = holding(CYAN, way * 2.4)
    local paddle = session.paddles[CYAN]
    play(session, CYAN, input, 100)
    T.near(paddle.z, way * 7.5, 1e-9)
    T.near(ball.z, way * 9.2, 1e-9)
    T.near(select(2, on_face(ball, paddle)), 0, 1e-9)
    play(session, CYAN, { dir = -way, fire = false }, 30)
    T.near(ball.z, paddle.z + way * 2.4, 1e-9)
  end
  for _, twist in ipairs({ TWIST_UP, TWIST_DOWN }) do
    local session, ball = holding(CYAN, 2.4, 6.8)
    play(session, CYAN, DOWN, 20)
    play(session, CYAN, twist, 40)
    T.ok(ball.z <= 9.2 + 1e-9, "inside the Court")
    T.near(select(2, on_face(ball, session.paddles[CYAN])), 0, 1e-9)
  end
end

tests["a fresh press of Fire with no direction lets go as a Plain Return, by the segment the Ball is on"] = function()
  for _, case in ipairs({ { 0.2, 1.25 }, { -2.3, -15 }, { 1, 5 } }) do
    local session, ball = holding(CYAN, case[1])
    play(session, CYAN, STILL, 20)
    local events = play(session, CYAN, FIRE)
    T.same_list(types(events), { "let_go", "return" })
    T.equal(events[2].kind, "plain")
    T.near(ball.vx, 7.5, 1e-9)
    -- Held to 60 degrees from straight across.
    T.near(ball.vz, math.max(-7.5 * math.sqrt(3), case[2]), 1e-9)
    T.same_list({ session.rally.length, session.rally.returns[CYAN], ball.returned_by }, { 1, 1, CYAN })
    T.same_list(types(play(session, CYAN, FIRE, 30)), {}, "one Return only")
  end
end

tests["the Paddle's English counts as the Ball is let go of"] = function()
  local session, ball = holding(CYAN, 0.2)
  play(session, CYAN, STILL, 160)
  only(play(session, CYAN, DOWN, 20), "let_go") -- time runs out while the Paddle moves at its top speed of 15
  T.near(ball.vz, 1.25 + 15 / 2, 1e-9)
end

tests["Fire held since before the Catch doesn't let go: only a fresh press does"] = function()
  local session = rally_with(at_face(CYAN))
  give(session, CYAN, "magnet")
  T.same_list(types(play(session, CYAN, FIRE, 60)), { "catch" })
  T.same_list(types(play(session, CYAN, STILL, 5)), {})
  T.same_list(types(play(session, CYAN, FIRE)), { "let_go", "return" })
end

tests["after 1.5 seconds the Ball leaves by itself as a Plain Return, also from a Twist"] = function()
  for _, input in ipairs({ STILL, TWIST_DOWN }) do
    local session = holding(CYAN, 1)
    local early = play(session, CYAN, input, 179)
    for _, event in ipairs(early) do T.ok(event.type ~= "let_go", "not yet") end
    local events = play(session, CYAN, input)
    T.same_list(types(events), { "let_go", "return" })
    T.equal(events[2].kind, "plain")
  end
end

tests["its time doesn't run in a hitstop"] = function()
  local session = holding(CYAN)
  session.hitstop = 60 * DT
  while session.hitstop > 0 do T.equal(#session:step(IDLE, DT), 0) end
  T.same_list(types(play(session, CYAN, STILL, 179)), {})
  T.same_list(types(play(session, CYAN, STILL)), { "let_go", "return" })
end

-- From the left end: turned down, the face points down, and its lower half is the Backward one.
tests["releasing Fire from a Twist lets go at once, square to the face: a Smash off the Backward half, a Block off the Forward half"] = function()
  for kind, z in pairs({ smash = 1, block = -1 }) do
    for _, player in ipairs({ CYAN, ORANGE }) do
      local session, ball = holding(player, z)
      play(session, player, TWIST_DOWN, 25)
      local events = play(session, player, STILL)
      T.same_list(types(events), { "swing", "let_go", "return" })
      T.equal(events[3].kind, kind)
      T.equal(ball[kind == "smash" and "smashed" or "blocked"], true)
      -- Three steps of 0.12, 0.25 and 0.36 up the slope, drawn 1.6 times as far round.
      T.near(ball.vz / math.abs(ball.vx), math.tan(1.6 * math.atan(0.36)), 1e-9, "its angle")
      T.near(math.abs(ball.vx), kind == "smash" and 7.5 + 1.5 * 3.75 or 7.5, 1e-9, "its speed")
      T.equal(session.rally.steps, kind == "smash" and 1.5 or 0)
      T.equal(session.hitstop > 0, kind == "smash")
    end
  end
end

tests["a Block of a fast Ball leaves at half the speed it was caught at"] = function()
  local ball = at_face(CYAN, -1)
  local session = rally_with(ball)
  session.rally:set_steps(6)
  ball.vx = -30
  give(session, CYAN, "magnet")
  until_event(session, "catch")
  play(session, CYAN, TWIST_DOWN, 5)
  play(session, CYAN, STILL)
  T.near(ball.vx, 15, 1e-9)
end

tests["a Catch is one Return however it's let go of, wherever the Paddle is"] = function()
  for _, paddle_z in ipairs({ -7.5, -3, 7.5 }) do
    for _, z in ipairs({ -2.4, -1, 1, 2.4 }) do
      if math.abs(paddle_z + z) <= 9.2 then
        for _, twist in ipairs({ TWIST_UP, TWIST_DOWN }) do
          for _, wound in ipairs({ 1, 15, 25 }) do
            local session, ball = holding(CYAN, z, paddle_z)
            session.rally:set_steps(3) -- a Smash now Staggers
            play(session, CYAN, twist, wound)
            local seen = {}
            for _, event in ipairs(play(session, CYAN, STILL, 40)) do
              if event.type ~= "wall" then table.insert(seen, event.type) end
            end
            T.same_list(seen, { "swing", "let_go", "return" }, ("at %g, %g, wound %d"):format(paddle_z, z, wound))
            T.equal(session.rally.length, 1)
            T.ok(ball.vx > 0, "it flies on")
          end
        end
      end
    end
  end
end

tests["a mouse player taps the button to let go, or holds it and flicks to Twist"] = function()
  local function mouse(fire, dir) return { dir = dir or 0, fire = fire, aim = 0 } end
  local session = holding(CYAN, 1)
  T.same_list(types(play(session, CYAN, mouse(true), 8)), {}, "it may still be a flick")
  T.same_list(types(play(session, CYAN, mouse(false))), { "let_go", "return" })

  session = holding(CYAN, 1)
  play(session, CYAN, mouse(true), 8)
  T.same_list(types(play(session, CYAN, mouse(true, 1))), { "twist" })
  play(session, CYAN, mouse(true), 15)
  local events = play(session, CYAN, mouse(false))
  T.same_list(types(events), { "swing", "let_go", "return" })
  T.equal(events[3].kind, "smash")
end

tests["a second Ball can be returned while one is held"] = function()
  local session, held = holding(CYAN, 1)
  local other = at_face(CYAN, -1)
  session.balls = { other, held }
  T.equal(until_event(session, "return").ball, other)
  T.equal(held.vx, 0, "still held")
  T.equal(held.z, 1)
  T.equal(until_event(session, "return").ball, held)
end

tests["a Paddle that grows while holding keeps the Ball where it is, and its longer segment counts"] = function()
  local session, ball = holding(CYAN, 2.3)
  session.paddles[CYAN]:resize(3.15)
  play(session, CYAN, STILL)
  T.equal(ball.z, 2.3)
  play(session, CYAN, FIRE)
  T.near(ball.vz, 10, 1e-9, "the seventh segment, no longer the eighth")
end

tests["a Paddle that shrinks while holding keeps the Ball on its face"] = function()
  local session, ball = holding(CYAN, 2.4)
  session.paddles[CYAN]:resize(1)
  play(session, CYAN, STILL)
  T.near(ball.z, 1.4, 1e-9)
end

tests["the Rally's end takes the Magnet away"] = function()
  local session = rally_with(Ball.new({ x = 14, z = 8, vx = 20 }))
  give(session, CYAN, "magnet")
  until_event(session, "ace")
  T.equal(session.pickups:has(CYAN, "magnet"), false)
end

-- A Playground with a player at each side, where cyan holds a Catch.
local function playground_holding()
  local session = Session.new({ kind = "playground", sides = { "player", "player" }, random = Random.new(1), pickup_random = Random.new(1) })
  while session.phase ~= "rally" do session:step(IDLE, DT) end
  local ball = at_face(CYAN)
  session.balls = { ball }
  give(session, CYAN, "magnet")
  until_event(session, "catch")
  return session, ball
end

tests["in the Playground, the speed set by hand leaves a held Ball where it is, and it leaves at that speed"] = function()
  local session, ball = playground_holding()
  session:set_steps(4)
  T.equal(ball.vx, 0)
  play(session, CYAN, FIRE)
  T.equal(ball.vx, 22.5)
end

tests["in the Playground, a side that changes hands lets go of the Ball"] = function()
  for _, who in ipairs({ "cpu", "empty" }) do
    local session = playground_holding()
    session:change_hands(CYAN, who)
    T.same_list(types(play(session, CYAN, STILL)), { "let_go", "return" })
  end
end

tests["in the Playground, serving again forgets a Catch"] = function()
  local session, ball = playground_holding()
  session:serve_again()
  T.ok(until_event(session, "served").ball ~= ball)
  for _, event in ipairs(play(session, CYAN, STILL, 60)) do T.ok(event.type ~= "let_go") end
end

return tests
