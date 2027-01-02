-- A Session's rules in a Match, from the Opening to the end. The Playground's are in tests/session_playground.lua.

local Random = require("src.random")
local Session = require("src.session")
local T = require("tests.support")

local DT = T.DT
local CYAN, ORANGE = T.CYAN, T.ORANGE
local IDLE = { dir = 0, fire = false }
local TWO_PLAYERS = { "player", "player" }

local tests = {}

-- A source of random numbers that gives these in turn, over and over.
local function numbers(...)
  local list, i = { ... }, 0
  return function()
    i = i % #list + 1
    return list[i]
  end
end

local function new_match(random, sides)
  return Session.new({ kind = "match", sides = sides or TWO_PLAYERS, random = random, pickup_random = Random.new(1) })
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

-- The Omarchy version's Opening lasts 2.02 seconds, and the first Serve waits a second more.
local FIRST_SERVE = 3.02

tests["the Serves left, the Paddles and the Ball arrive in turn, and the first Serve is a second later"] = function()
  local session = new_match(numbers(0.5))
  T.equal(session.phase, "opening")
  local seen, at, t = {}, {}, 0
  while session.phase ~= "rally" do
    t = t + DT
    for _, event in ipairs(session:step({ IDLE, IDLE }, DT)) do
      table.insert(seen, event.type)
      at[event.type] = t
    end
  end
  T.same_list(seen, { "serves_in", "paddles_in", "ball_in", "served" })
  T.near(at.paddles_in, 1.6, 2 * DT)
  T.near(at.ball_in, 2.02, 2 * DT)
  T.near(at.served, FIRST_SERVE, 2 * DT)
  T.equal(session.balls[1].x, 0)
  T.equal(session.balls[1].z, 0)
  T.equal(session.balls[1].vx, -7.5, "the first Serve goes to cyan")
end

tests["no Paddle moves or Twists before it has arrived"] = function()
  local session = new_match(numbers(0.5))
  local inputs = { { dir = -1, fire = false }, { dir = 1, fire = true } }
  local arrived = false
  while not arrived do
    T.same_list({ session.paddles[CYAN].z, session.paddles[ORANGE].z }, { 0, 0 })
    T.ok(session.paddles[ORANGE].stroke:is_upright())
    for _, event in ipairs(session:step(inputs, DT)) do arrived = arrived or event.type == "paddles_in" end
  end
  session:step(inputs, DT)
  T.ok(session.paddles[CYAN].z < 0, "it moves once it has")
end

tests["a Fire held from before the Match is not a Twist"] = function()
  local session = new_match(numbers(0.5))
  local inputs = { IDLE, { dir = 1, fire = true } }
  until_event(session, "served", 4, inputs)
  T.ok(session.paddles[ORANGE].stroke:is_upright())
end

tests["a Serve leaves up or down the Court, between 0.6 and 3.7 along it"] = function()
  for _, case in ipairs({ { 0, 0, -0.6 }, { 0, 0.9, 0.6 }, { 1, 0, -3.7 }, { 1, 0.9, 3.7 } }) do
    local session = new_match(numbers(0, case[1], case[2]))
    until_event(session, "served", 4)
    T.near(session.balls[1].vz, case[3], 1e-9)
  end
end

-- Each player's direction for a Rally of `returns` Returns: they go after the Ball until it has
-- had that many, then keep out of its way.
local function directions(session, returns)
  local inputs, ball = {}, session.balls[1]
  for i, paddle in ipairs(session.paddles) do
    local off, dir = ball.z - paddle.z, 0
    if session.rally.length >= returns then
      dir = ball.z > 0 and -1 or 1
    elseif math.abs(off) > 0.3 then
      dir = off > 0 and 1 or -1
    end
    inputs[i] = { dir = dir, fire = false }
  end
  return inputs
end

-- Plays until the Ball leaves the Court after `returns` Returns; returns the Ace or the Miss.
local function play_rally(session, returns)
  for _ = 1, 60 / DT do
    for _, event in ipairs(session:step(directions(session, returns), DT)) do
      if event.type == "ace" or event.type == "miss" then
        T.equal(session.rally.length, returns, "Returns")
        return event
      end
    end
  end
  error("the Ball never left the Court", 2)
end

tests["an Ace pays its bonus, and is served again to the same player with no Serve used up"] = function()
  local session = new_match(numbers(0.5))
  local ace = play_rally(session, 0)
  T.equal(ace.type, "ace")
  T.equal(ace.player, CYAN, "who let it past")
  T.equal(ace.side, T.LEFT)
  T.same_list(ace.earned, { 0, 50 })
  T.same_list(session.match:points(), { 0, 50 })
  T.equal(session.match.serves_left, 9)
  local served, waited = until_event(session, "served", 5, TOP)
  T.equal(served.side, T.LEFT)
  T.near(waited, 1.8, 3 * DT)
end

tests["a Miss pays both players, uses up a Serve, and is served to whoever missed"] = function()
  local session = new_match(numbers(0.5))
  local miss = play_rally(session, 3)
  T.equal(miss.type, "miss")
  T.equal(miss.player, ORANGE)
  T.equal(miss.side, T.RIGHT)
  T.same_list(miss.earned, { 20, 5 })
  T.same_list(session.match:points(), { 20, 5 })
  T.equal(session.match.serves_left, 8)
  T.equal(session.rally.length, 3, "the Rally length stays to be read")
  T.equal(until_event(session, "served", 5, TOP).side, T.RIGHT)
  T.equal(session.rally.length, 0)
end

-- Nine Rallies' lengths that leave the Points level: a player who misses after one Return each
-- gives 5 away, and one who misses a Return gives 10.
local LEVEL_RALLIES = { 2, 2, 1, 2, 2, 1, 2, 2, 1 }

-- The first of these events: { type = true, ... }.
local function first_of(session, types)
  for _ = 1, 60 / DT do
    for _, event in ipairs(session:step({ IDLE, IDLE }, DT)) do
      if types[event.type] then return event end
    end
  end
  error("none of them came", 2)
end

tests["Extra Serves follow while the Points are level, then the player ahead wins"] = function()
  local session = new_match(numbers(0.5))
  for i, returns in ipairs(LEVEL_RALLIES) do
    play_rally(session, returns)
    local next_event = first_of(session, { served = true, extra_serve = true, finished = true })
    T.equal(next_event.type, i < 9 and "served" or "extra_serve", "after Miss " .. i)
  end
  T.equal(session.match.serves_left, 0)
  local points = session.match:points()
  T.equal(points[CYAN], points[ORANGE])
  play_rally(session, 0) -- to orange, who missed last
  local finished = first_of(session, { served = true, extra_serve = true, finished = true })
  T.equal(finished.type, "finished")
  T.equal(finished.winner, CYAN)
  T.same_list(finished.points, { points[CYAN] + 50, points[ORANGE] })
end

-- Plays a whole Match in which each Serve gets one Return; returns the finished event.
local function play_match(session)
  for _ = 1, 9 do play_rally(session, 1) end
  return until_event(session, "finished", 2)
end

tests["a Match finishes once, a moment after its last Miss, and nothing follows"] = function()
  local session = new_match(numbers(0.5))
  T.equal(play_match(session).winner, CYAN)
  for _ = 1, 5 / DT do T.equal(#session:step({ IDLE, IDLE }, DT), 0) end
end

tests["only a one-player Match gives Points for the Highscore, its player's own"] = function()
  T.equal(play_match(new_match(numbers(0.5), { "player", "cpu" })).highscore, 50)
  T.equal(play_match(new_match(numbers(0.5), { "player", "player" })).highscore, nil)
  local attract = Session.new({ kind = "attract", sides = { "cpu", "cpu" }, random = numbers(0.5), pickup_random = Random.new(1) })
  T.equal(play_match(attract).highscore, nil)
end

tests["each Serve picks a Backdrop pattern different from the last, and all four come up"] = function()
  local session = new_match(Random.new(1))
  local count, last = { 0, 0, 0, 0 }, nil
  for _ = 1, 40 do
    play_rally(session, 0)
    local pattern = session.backdrop_pattern
    T.ok(pattern ~= last, "the same pattern twice running")
    count[pattern], last = count[pattern] + 1, pattern
  end
  for pattern, times in ipairs(count) do T.ok(times > 0, "pattern " .. pattern .. " never came") end
end

tests["a Backdrop pattern is chosen as the Ball starts to wait, and kept until the next"] = function()
  local session = new_match(numbers(0, 0.5, 0.9, 0.7))
  T.equal(session.backdrop_pattern, 1)
  play_rally(session, 0)
  T.equal(session.backdrop_pattern, 1)
  while session.phase == "out" do session:step({ IDLE, IDLE }, DT) end
  T.equal(session.backdrop_pattern, 4)
end

-- The scripted players of the recorded Matches: they follow the Ball, but for a while each plays
-- to Miss, and in turns they wind up as it comes and let go as it arrives.
local function scripted_input(session, player, step)
  local paddle, ball = session.paddles[player], session.balls[1]
  local off, dir = ball.z - paddle.z, 0
  if step // 600 % 5 == (player == CYAN and 4 or 2) then
    dir = ball.z > 0 and -1 or 1
  elseif math.abs(off) >= (player == CYAN and 0.3 or 1) then
    dir = off > 0 and 1 or -1
  end
  local arrives_in = math.abs(ball.x - paddle.side * 14) / math.max(1, math.abs(ball.vx))
  local fire = ball.vx * paddle.side > 0 and step // 900 % 2 == player - 1
    and arrives_in < 0.45 and arrives_in > 0.09 - 0.02 * (step // 900 % 3)
  if fire and dir == 0 then dir = step // 450 % 2 == 1 and 1 or -1 end
  return { dir = dir, fire = fire }
end

-- How these Matches ended in the Omarchy version's own play.js, with the same seed and players.
local PLAYED = {
  { seed = 1, winner = CYAN, points = { 255, 125 }, steps = 12719 },
  { seed = 2, winner = ORANGE, points = { 130, 205 }, steps = 13493 },
  { seed = 3, winner = CYAN, points = { 275, 130 }, steps = 13867 },
}

tests["a seeded Match with scripted players ends as in the Omarchy version"] = function()
  for _, played in ipairs(PLAYED) do
    local session, step, finished = new_match(Random.new(played.seed)), 0, nil
    while not finished and step < 20000 do
      local inputs = { scripted_input(session, CYAN, step), scripted_input(session, ORANGE, step) }
      for _, event in ipairs(session:step(inputs, DT)) do
        if event.type == "finished" then finished = event end
      end
      step = step + 1
    end
    local what = "seed " .. played.seed
    T.ok(finished, what .. " never finished")
    T.equal(finished.winner, played.winner, what)
    T.same_list(finished.points, played.points, what)
    T.equal(step, played.steps, what .. ", steps")
  end
end

tests["two players can keep a Rally going"] = function()
  local session = new_match(numbers(0.5))
  local returns = 0
  for _ = 1, 60 / DT do
    local inputs = {}
    for i, paddle in ipairs(session.paddles) do
      local off = session.balls[1].z - paddle.z
      inputs[i] = { dir = math.abs(off) < 0.3 and 0 or off > 0 and 1 or -1, fire = false }
    end
    for _, event in ipairs(session:step(inputs, DT)) do
      if event.type == "return" then returns = returns + 1 end
      T.ok(event.type ~= "miss" and event.type ~= "ace", "the Ball left the Court")
    end
  end
  T.ok(returns > 10, returns .. " Returns")
  T.equal(session.rally.length, returns)
end

tests["the Paddles move while the Ball waits to be served"] = function()
  local session = new_match(numbers(0.5))
  while session.phase ~= "serve" do session:step({ IDLE, IDLE }, DT) end
  for _ = 1, 30 do session:step(TOP, DT) end
  T.ok(session.paddles[1].z < -1)
  T.ok(session.paddles[2].z < -1)
end

tests["each step keeps where the Ball was, and a new Serve doesn't drag it back from where it left"] = function()
  local session = new_match(numbers(0.5))
  until_event(session, "served", 4)
  session:step(TOP, DT)
  local x = session.balls[1].x
  session:step(TOP, DT)
  T.equal(session.balls[1].prev_x, x)
  until_event(session, "ace", 5, TOP)
  while session.phase == "out" do session:step(TOP, DT) end
  T.equal(session.balls[1].prev_x, 0)
  T.equal(session.balls[1].x, 0)
end

tests["a Twist, each step it winds up and its Swing are reported, with the Paddle"] = function()
  local session = new_match(numbers(0.5))
  while session.phase ~= "serve" do session:step({ IDLE, IDLE }, DT) end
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
  until_event(session, "served", 4)
  local cyan, ball = session.paddles[T.CYAN], session.balls[1]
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
  local session = new_match(numbers(0.5))
  T.equal(smash_serve(session).kind, "smash")
  local ball, cyan, orange = session.balls[1], session.paddles[1], session.paddles[2]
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
