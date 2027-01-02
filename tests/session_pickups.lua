-- Pick-ups through a Session's step: when one appears, who collects it, and what a Shield does.

local Ball = require("src.ball")
local KINDS = require("src.pickup_kinds")
local PickupSupport = require("tests.pickup_support")
local Random = require("src.random")
local Session = require("src.session")
local T = require("tests.support")

local DT, CYAN, ORANGE = T.DT, T.CYAN, T.ORANGE
local rally_with, until_event = PickupSupport.rally_with, PickupSupport.until_event

local tests = {}

local function match(options)
  options = options or {}
  return Session.new({
    kind = options.kind or "match", sides = { "player", "player" }, random = Random.new(1),
    pickups = options.pickups, pickup_random = options.pickup_random or Random.new(1),
  })
end

-- Steps `session` with both players after the Ball until its Rally length is `length`. Returns every Pick-up event, each
-- with the Rally length it came `at`.
local function play_to(session, length)
  local seen = {}
  for _ = 1, 120 / DT do
    for _, event in ipairs(session:step(PickupSupport.follow(session), DT)) do
      if event.type:match("^pickup_") then
        event.at = session.rally.length
        table.insert(seen, event)
      end
      if event.type == "miss" or event.type == "ace" then error("the Rally ended early", 2) end
    end
    if session.rally.length >= length then return seen end
  end
  error("no such Rally length", 2)
end

-- The Ball flies from the left at the one waiting, after cyan's Return.
local function aim_at_waiting(session, returned_by)
  local ball = Ball.new({ x = -4, z = session.pickups.waiting.z, vx = 7.5 })
  ball.returned_by = returned_by
  session.balls = { ball }
  return ball
end

-- At the top end of the Net, where a Ball that's followed seldom goes.
local function at_the_top() return 0 end

tests["one appears at the sixth Return, and no other while it waits"] = function()
  local session = match({ pickup_random = at_the_top })
  local seen = play_to(session, 6)
  for length = 7, 13 do
    session.balls[1].z, session.balls[1].vz = 2, 0 -- clear of the top
    for _, event in ipairs(play_to(session, length)) do table.insert(seen, event) end
  end
  T.same_list(T.pluck(seen, "type"), { "pickup_appeared" })
  T.equal(seen[1].at, 6, "Returns")
  T.near(seen[1].z, -8.4, 1e-9, "its height: 1.2 from the Wall")
  T.equal(session.pickups.waiting.z, seen[1].z, "it stays still")
end

tests["the next one appears at the sixth Return after the last was collected"] = function()
  local session = match({ pickup_random = at_the_top })
  play_to(session, 8)
  aim_at_waiting(session, CYAN)
  local seen = play_to(session, 14)
  T.same_list(T.pluck(seen, "type"), { "pickup_collected", "pickup_appeared" })
  T.same_list(T.pluck(seen, "at"), { 8, 14 })
end

tests["it appears at any height that leaves it wholly inside the Court"] = function()
  for _, case in ipairs({ { 0, -8.4 }, { 0.5, 0 }, { 0.75, 4.2 }, { 1 - 1e-12, 8.4 } }) do
    local session = match({ pickup_random = function() return case[1] end })
    T.near(play_to(session, 6)[1].z, case[2], 1e-9)
  end
end

tests["it's never the same kind twice running, from one Rally to the next too, and every kind comes"] = function()
  local session, last, seen = match({ pickup_random = Random.new(1) }), nil, {}
  for _ = 1, 24 do
    session.match.serves_left = 9
    local kind = play_to(session, 6)[1].kind
    T.ok(kind ~= last, "twice running: " .. kind)
    last, seen[kind] = kind, true
    session.balls = { Ball.new({ x = 15, z = 8, vx = 7.5 }) }
    until_event(session, "served")
  end
  for _, kind in ipairs(KINDS) do T.ok(seen[kind.key], "never a " .. kind.name) end
end

tests["a Ball that flies through it collects it for the last player to return it, and flies on unchanged"] = function()
  for _, player in ipairs({ CYAN, ORANGE }) do
    local ball = Ball.new({ x = -4, z = 2, vx = 7.5, vz = 0.5 })
    ball.returned_by = player
    local session = rally_with(ball)
    PickupSupport.wait_on_net(session, "shield", 2)
    local event = until_event(session, "pickup_collected")
    T.equal(event.player, player)
    T.equal(event.ball, ball)
    T.equal(event.kind, "shield")
    T.equal(session.pickups.waiting, nil)
    T.same_list({ ball.vx, ball.vz, ball.returned_by }, { 7.5, 0.5, player })
  end
end

tests["touching its edge is enough to collect it, however fast, and passing beside it is not"] = function()
  for _, case in ipairs({ { 1.5, true }, { 1.7, false } }) do
    local ball = Ball.new({ x = -4, z = case[1], vx = 120 })
    ball.returned_by = CYAN
    local session = rally_with(ball)
    PickupSupport.wait_on_net(session, "shield", 0)
    for _ = 1, 8 do session:step(PickupSupport.IDLE, DT) end
    T.equal(session.pickups.waiting == nil, case[2], "collected from " .. case[1])
  end
end

-- A Ball going past `player`'s Paddle, which has a Shield, last returned by the other.
local function past_shielded(player, at)
  at = at or {}
  local side = player == CYAN and -1 or 1
  local ball = Ball.new({ x = side * 15, z = at.z or 5, vx = side * (at.vx or 7.5), vz = at.vz or 3 })
  ball.returned_by = 3 - player
  local session = rally_with(ball)
  PickupSupport.give(session, player, "shield")
  return session, ball
end

tests["a Shield sends the Ball back at the Rally's speed, its angle mirrored and no look left"] = function()
  for _, player in ipairs({ CYAN, ORANGE }) do
    for _, look in ipairs({ "smashed", "blocked" }) do
      local session, ball = past_shielded(player, { vx = 8, vz = 4 })
      ball[look] = true
      session.rally:set_steps(2)
      local event = until_event(session, "shield_save")
      T.equal(event.player, player)
      T.equal(event.ball, ball)
      T.near(ball.vx, (player == CYAN and 1 or -1) * 15, 1e-9)
      T.near(ball.vz, 7.5, 1e-9)
      T.equal(ball[look], false, look)
    end
  end
end

tests["a Shield save is no Return: no Points, no Rally length, and the same player returned the Ball last"] = function()
  local session, ball = past_shielded(CYAN, { vz = 0 })
  session.rally.length, session.rally.returns = 5, { 2, 3 }
  until_event(session, "shield_save")
  T.equal(session.rally.length, 5)
  T.same_list(session.rally.returns, { 2, 3 })
  T.same_list(session.match:points(), { 0, 0 })
  T.equal(ball.returned_by, ORANGE)
  PickupSupport.wait_on_net(session, "shield", ball.z)
  T.equal(until_event(session, "pickup_collected").player, ORANGE, "who it's for on the way back")
end

tests["a Shield saves one Ball, and the next one past is a Miss"] = function()
  local session, ball = past_shielded(CYAN)
  session.rally.length, session.rally.returns = 1, { 0, 1 }
  until_event(session, "shield_save")
  T.equal(session.pickups:has(CYAN, "shield"), false)
  ball.x, ball.vx = -15, -7.5
  T.equal(until_event(session, "miss").player, CYAN)
end

tests["the saved Ball flies back through its own Paddle, and the other one returns it"] = function()
  local session, ball = past_shielded(CYAN, { z = 0, vz = 0 })
  until_event(session, "shield_save")
  local event = until_event(session, "return", 6)
  T.equal(event.paddle.player, ORANGE)
  T.equal(session.rally.returns[CYAN], 0)
  ball.z, ball.vz = 0, 0
  T.equal(until_event(session, "return", 6).paddle.player, CYAN, "after that it meets cyan's face again")
  T.equal(ball.returned_by, CYAN)
end

tests["a Paddle still plays a late Side touch before its Shield"] = function()
  local session, ball = past_shielded(CYAN)
  ball.x, ball.z, ball.vz = -14.3, 2.8, -20
  T.ok(until_event(session, "side_touch").first)
  T.ok(session.pickups:has(CYAN, "shield"), "it's kept")
end

tests["a Shield closes only its collector's end"] = function()
  local session, ball = past_shielded(CYAN)
  ball.x, ball.vx, session.rally.returns[CYAN] = 15, 7.5, 1
  T.equal(until_event(session, "miss").player, ORANGE)
end

tests["collecting a Shield while having one changes nothing"] = function()
  local session, ball = past_shielded(CYAN)
  ball.x, ball.z, ball.vx, ball.vz, ball.returned_by = -3, 0, 7.5, 0, CYAN
  PickupSupport.wait_on_net(session, "shield", 0)
  until_event(session, "pickup_collected")
  ball.x, ball.z, ball.vx, ball.vz = -15, 5, -7.5, 0
  until_event(session, "shield_save")
  T.equal(session.pickups:has(CYAN, "shield"), false, "a second Shield")
end

tests["the Rally's end takes away the one waiting and both players' Shields, and the count starts again"] = function()
  local session = match({ pickup_random = at_the_top })
  play_to(session, 8)
  PickupSupport.give(session, CYAN, "shield")
  session.balls = { Ball.new({ x = 15, z = 8, vx = 7.5 }) }
  until_event(session, "miss")
  T.equal(session.pickups.waiting, nil)
  T.equal(session.pickups:has(CYAN, "shield"), false)
  until_event(session, "served")
  T.equal(play_to(session, 6)[1].at, 6, "Returns after the next Serve")
end

tests["Extra Serves and Attract mode have Pick-ups too"] = function()
  local extra = match()
  extra.match.serves_left = 0
  T.ok(extra.match:is_extra_serve())
  T.equal(play_to(extra, 6)[1].type, "pickup_appeared")
  T.equal(play_to(match({ kind = "attract" }), 6)[1].type, "pickup_appeared")
end

tests["the Playground has none by itself"] = function()
  T.equal(#play_to(match({ kind = "playground" }), 8), 0)
end

-- The Playground in its first Rally, with `key` chosen and a Ball that cyan returned going straight along the middle.
local function practise(key, options)
  options = options or {}
  local session = Session.new({
    kind = "playground", sides = options.sides or { "player", "empty" }, random = Random.new(1),
    pickup_random = options.random or Random.new(1),
  })
  until_event(session, "served")
  local ball = Ball.new({ x = -2, vx = 7.5 })
  ball.returned_by = CYAN
  session.balls = { ball }
  session:choose_pickup(key)
  return session, ball
end

tests["the one chosen in the Playground waits on the Net at once, even before the first Serve"] = function()
  local session = match({ kind = "playground" })
  session:choose_pickup("shield")
  local event = session:step(PickupSupport.IDLE, DT)[1]
  T.same_list({ event.type, event.kind }, { "pickup_appeared", "shield" })
  T.equal(session.pickups.waiting.kind, "shield")
  T.equal(session.pickups.waiting.z, event.z)
end

tests["it's back two seconds after it's collected, at another height"] = function()
  local heights = { 0.5, 1 }
  local session = practise("shield", { random = function() return table.remove(heights, 1) end })
  T.equal(until_event(session, "pickup_appeared").z, 0)
  until_event(session, "pickup_collected")
  local steps, event = 0, nil
  repeat
    steps = steps + 1
    for _, seen in ipairs(session:step(PickupSupport.IDLE, DT)) do
      if seen.type == "pickup_appeared" then event = seen end
    end
  until event or steps > 600
  T.near(steps * DT, 2, 2 * DT)
  T.near(event.z, 8.4, 1e-9)
end

tests["choosing none takes it off the Net, and it doesn't come back"] = function()
  local session = practise("shield", { random = function() return 1 end })
  until_event(session, "pickup_appeared")
  session:choose_pickup(nil)
  T.equal(session.pickups.waiting, nil)
  T.ok(not pcall(until_event, session, "pickup_appeared", 5))
end

tests["in the Playground a Shield saves the Ball before the end Wall, and the next end Wall ends effects but not the wait"] = function()
  local session, ball = practise("shield", { random = function() return 1 end })
  PickupSupport.give(session, CYAN, "shield")
  PickupSupport.give(session, ORANGE, "shield")
  until_event(session, "pickup_appeared", 6)
  ball.x, ball.z, ball.vx, ball.vz = 15, 0, 7.5, 0
  for _ = 1, 60 do
    for _, event in ipairs(session:step(PickupSupport.IDLE, DT)) do T.ok(event.type ~= "end_wall", "an end Wall first") end
  end
  T.equal(session.pickups:has(ORANGE, "shield"), false, "used up")
  T.equal(session.pickups:has(CYAN, "shield"), true, "a Shield save ends no Rally")
  ball.x, ball.vx = 15, 7.5
  until_event(session, "end_wall")
  T.equal(session.pickups:has(CYAN, "shield"), false, "at the end Wall")
  T.ok(session.pickups.waiting, "it still waits")
end

tests["serving again ends effects, and leaves the one on the Net there"] = function()
  local session = practise("shield", { random = function() return 1 end })
  PickupSupport.give(session, CYAN, "shield")
  until_event(session, "pickup_appeared")
  session:serve_again()
  T.equal(session.pickups:has(CYAN, "shield"), false)
  T.ok(session.pickups.waiting, "it still waits")
end

tests["switched off, none ever appears, and they draw no random number"] = function()
  local session = match({ pickups = false, pickup_random = function() error("a number was drawn") end })
  T.equal(#play_to(session, 14), 0)
end

tests["a Session with Pick-ups isn't made without random numbers for them"] = function()
  local options = { kind = "match", sides = { "player", "player" }, random = Random.new(1) }
  T.ok(not pcall(Session.new, options), "with none")
  options.pickups = false
  T.ok(Session.new(options), "switched off")
end

tests["they never draw from the Session's random numbers"] = function()
  local function drawn(pickups)
    local count, random = 0, Random.new(1)
    local session = Session.new({
      kind = "match", sides = { "player", "player" }, pickups = pickups, pickup_random = at_the_top,
      random = function()
        count = count + 1
        return random()
      end,
    })
    play_to(session, 8)
    return count
  end
  T.equal(drawn(nil), drawn(false))
end

return tests
