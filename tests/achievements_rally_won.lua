-- The Achievements for how a Rally is won, and Hold That Thought, through the Session's step: each Return is played by its
-- inputs, with the Ball put in front of the Paddle by hand.

local AchievementSupport = require("tests.achievement_support")
local PickupSupport = require("tests.pickup_support")
local T = require("tests.support")

local tests = {}

local CYAN, ORANGE = T.CYAN, T.ORANGE
local STILL = { dir = 0, fire = false }
local TWIST_DOWN = { dir = 1, fire = true }

local function side_of(player) return player == CYAN and -1 or 1 end

-- One step with `input` from `player` alone.
local function step(game, player, input)
  local inputs = { STILL, STILL }
  inputs[player] = input
  return game:step(inputs)
end

local function put(ball, x, z, vx)
  ball.x, ball.z, ball.vx, ball.vz = x, z, vx, 0
end

-- A one-player Match, cyan the player's unless given, in its first Rally. Returns its Ball too.
local function in_rally(player)
  local game = AchievementSupport.start({ sides = player == ORANGE and { "cpu", "player" } or nil })
  game:until_event("served", function() return PickupSupport.IDLE end)
  return game, game.session.balls[1]
end

-- Keeps `ball` still, off the way, until `player`'s Paddle is upright and nothing is frozen.
local function wait_ready(game, ball, player)
  local stroke = game.session.paddles[player].stroke
  repeat
    put(ball, side_of(player) * 6, 3, 0)
    step(game, player, STILL)
  until stroke:is_upright() and game.session.hitstop <= 0
end

-- Where the Ball meets a turned Paddle for each kind of Return in a Swing, from its middle, and how near it is as Fire is
-- let go of.
local SWINGS = { smash = { z = 1, at = 13.2 }, block = { z = -0.3, at = 12.7 } }

-- Has `player` return `ball` with a Return of this `kind`, or touch it with their Paddle's side.
---@param kind "plain"|"smash"|"block"|"side"
local function play_return(game, ball, player, kind)
  local side, swing = side_of(player), SWINGS[kind]
  wait_ready(game, ball, player)
  if kind == "side" then
    put(ball, side * 14.79, 0, -side * 0.1)
  else
    put(ball, side * 11.5, swing and swing.z or 0, side * 7.5)
  end
  for _ = 1, 60 do
    local twists = swing and math.abs(ball.x) < swing.at
    for _, event in ipairs(step(game, player, twists and TWIST_DOWN or STILL)) do
      if event.ball == ball and (event.type == "return" or event.type == "side_touch") then
        return T.equal(event.kind or "side", kind)
      end
    end
  end
  error("no Return", 2)
end

-- Has `player` catch `ball`, then let go of it after a Twist, off the half of their Paddle that the Ball is on: 1 from its
-- middle for a Smash, -1 for a Block. With no Twist it's a Plain Return.
local function catch_and_let_go(game, ball, player, z, twists)
  wait_ready(game, ball, player)
  PickupSupport.give(game.session, player, "magnet")
  put(ball, side_of(player) * 13, z, side_of(player) * 7.5)
  game:until_event("catch", function() return PickupSupport.IDLE end)
  if twists then
    for _ = 1, 25 do step(game, player, TWIST_DOWN) end
  end
  return game:until_event("return", function() return PickupSupport.IDLE end)
end

-- Has `ball` leave the Court past `player`, clear of their Paddle. Returns the event of that `type`, a Miss unless given.
local function leave(game, ball, player, type)
  put(ball, side_of(player) * 15, 8, side_of(player) * 20)
  return game:until_event(type or "miss", function() return PickupSupport.IDLE end)
end

-- Has `player`, who returned `ball` last, collect a Split with it. Returns the second Ball.
local function split(game, ball, player)
  PickupSupport.wait_on_net(game.session, "split", 0)
  put(ball, side_of(player) * 0.5, 0, -side_of(player) * 7.5)
  return game:until_event("split", function() return PickupSupport.IDLE end).second
end

-- Has `player`'s Shield save `ball`.
local function shield_save(game, ball, player)
  PickupSupport.give(game.session, player, "shield")
  leave(game, ball, player, "shield_save")
end

-- Goes on to the next Serve. Returns its Ball.
local function next_serve(game)
  return game:until_event("served", function() return PickupSupport.IDLE end).ball
end

tests["a Catch let go with a Smash earns Hold That Thought at once, on either side"] = function()
  for _, player in ipairs({ CYAN, ORANGE }) do
    local game, ball = in_rally(player)
    T.equal(catch_and_let_go(game, ball, player, 1, true).kind, "smash")
    T.equal(game:times("hold_that_thought"), 1)
  end
end

tests["a Catch let go with a Plain Return or a Block doesn't earn it, nor does a Smash of a Ball that isn't held"] = function()
  local game, ball = in_rally()
  T.equal(catch_and_let_go(game, ball, CYAN, 1, false).kind, "plain")
  T.equal(catch_and_let_go(game, ball, CYAN, -1, true).kind, "block")
  play_return(game, ball, CYAN, "smash")
  T.equal(game:times("hold_that_thought"), 0)
end

tests["the CPU opponent letting go with a Smash doesn't earn it"] = function()
  local game, ball = in_rally()
  T.equal(catch_and_let_go(game, ball, ORANGE, 1, true).kind, "smash")
  T.equal(game:times("hold_that_thought"), 0)
end

tests["a Rally won with a touch of the Paddle's side as the last Return earns Off the Rim as the Ball leaves"] = function()
  for _, player in ipairs({ CYAN, ORANGE }) do
    local game, ball = in_rally(player)
    play_return(game, ball, 3 - player, "plain")
    play_return(game, ball, player, "side")
    T.equal(game:times("off_the_rim"), 0, "before it leaves")
    leave(game, ball, 3 - player)
    T.equal(game:times("off_the_rim"), 1)
  end
end

tests["a Side touch before the last Return, or one that loses the Rally, doesn't earn it"] = function()
  local game, ball = in_rally()
  play_return(game, ball, CYAN, "side")
  play_return(game, ball, ORANGE, "plain")
  play_return(game, ball, CYAN, "plain")
  leave(game, ball, ORANGE)
  ball = next_serve(game)
  play_return(game, ball, CYAN, "side")
  leave(game, ball, CYAN)
  T.equal(game:times("off_the_rim"), 0)
end

tests["both Balls of a Split were last returned as the one that was Split"] = function()
  for first = 1, 2 do
    local game, ball = in_rally()
    play_return(game, ball, CYAN, "side")
    local balls = { ball, (split(game, ball, CYAN)) }
    leave(game, balls[first], ORANGE, "lost_ball")
    T.equal(game:times("off_the_rim"), 0, "a Lost Ball wins no Rally")
    leave(game, balls[3 - first], ORANGE)
    T.equal(game:times("off_the_rim"), 1)
  end
end

tests["a Rally won with a Block of a Smash as the last Return earns Extinguisher as the Ball leaves"] = function()
  for _, player in ipairs({ CYAN, ORANGE }) do
    local game, ball = in_rally(player)
    play_return(game, ball, 3 - player, "smash")
    play_return(game, ball, player, "block")
    T.equal(game:times("extinguisher"), 0, "before it leaves")
    leave(game, ball, 3 - player)
    T.equal(game:times("extinguisher"), 1)
  end
end

tests["a Block of a Ball with no Fire look doesn't earn it"] = function()
  local game, ball = in_rally()
  play_return(game, ball, ORANGE, "plain")
  play_return(game, ball, CYAN, "block")
  leave(game, ball, ORANGE)

  ball = next_serve(game)
  play_return(game, ball, CYAN, "smash")
  play_return(game, ball, ORANGE, "side")
  play_return(game, ball, CYAN, "block")
  leave(game, ball, ORANGE)

  -- A Shield puts the Fire look out, and so does a Catch.
  ball = next_serve(game)
  play_return(game, ball, ORANGE, "smash")
  shield_save(game, ball, CYAN)
  shield_save(game, ball, ORANGE)
  play_return(game, ball, CYAN, "block")
  leave(game, ball, ORANGE)

  ball = next_serve(game)
  play_return(game, ball, ORANGE, "smash")
  T.equal(catch_and_let_go(game, ball, CYAN, -1, true).kind, "block")
  leave(game, ball, ORANGE)
  T.equal(game:times("extinguisher"), 0)
end

tests["a Block of a Smash before the last Return doesn't earn it"] = function()
  local game, ball = in_rally()
  play_return(game, ball, ORANGE, "smash")
  play_return(game, ball, CYAN, "block")
  play_return(game, ball, ORANGE, "plain")
  play_return(game, ball, CYAN, "plain")
  leave(game, ball, ORANGE)
  T.equal(game:times("extinguisher"), 0)
end

tests["each Ball of a Split has a Fire look of its own"] = function()
  for first = 1, 2 do
    for times, put_out in pairs({ [0] = true, [1] = false }) do
      local game, ball = in_rally()
      play_return(game, ball, ORANGE, "smash")
      local balls = { ball, (split(game, ball, ORANGE)) }
      local saved, burning = balls[first], balls[3 - first]
      shield_save(game, saved, CYAN)
      shield_save(game, saved, ORANGE) -- or it would fly through cyan's Paddle
      local blocked, other = put_out and saved or burning, put_out and burning or saved
      play_return(game, blocked, CYAN, "block")
      leave(game, other, CYAN, "lost_ball")
      leave(game, blocked, ORANGE)
      T.equal(game:times("extinguisher"), times)
    end
  end
end

-- The ways a Rally ends for the player `me`, for Three Strikes.
local RALLIES = {
  smash = function(game, ball, me)
    play_return(game, ball, me, "smash")
    leave(game, ball, 3 - me)
  end,
  won_another_way = function(game, ball, me)
    play_return(game, ball, me, "smash")
    play_return(game, ball, 3 - me, "plain")
    play_return(game, ball, me, "plain")
    leave(game, ball, 3 - me)
  end,
  lost = function(game, ball, me)
    play_return(game, ball, me, "smash") -- as a Shield sends it back
    leave(game, ball, me)
  end,
  aced = function(game, ball, me) leave(game, ball, me, "ace") end,
  ace = function(game, ball, me) leave(game, ball, 3 - me, "ace") end,
}

-- How often Three Strikes is earned after each of these Rallies of one Match.
local function strikes_after(rallies, player)
  local game, ball = in_rally(player)
  local times = {}
  for i, how in ipairs(rallies) do
    if i > 1 then ball = next_serve(game) end
    RALLIES[how](game, ball, player or CYAN)
    times[i] = game:times("three_strikes")
  end
  return times
end

tests["three Rallies won in a row, each with a Smash as the last Return, earn Three Strikes as the third ends"] = function()
  for _, player in ipairs({ CYAN, ORANGE }) do
    T.same_list(strikes_after({ "smash", "smash", "smash" }, player), { 0, 0, 1 })
  end
end

tests["a Rally won another way or lost, or an Ace against the player, starts Three Strikes again"] = function()
  for _, how in ipairs({ "won_another_way", "lost", "aced" }) do
    T.same_list(strikes_after({ "smash", "smash", how, "smash", "smash", "smash" }), { 0, 0, 0, 0, 0, 1 }, how)
  end
end

tests["an Ace against the opponent doesn't break Three Strikes, and isn't one of them"] = function()
  T.same_list(strikes_after({ "smash", "ace", "smash", "ace", "smash" }), { 0, 0, 0, 0, 1 })
end

tests["a new Match starts Three Strikes again"] = function()
  T.same_list(strikes_after({ "smash", "smash" }), { 0, 0 })
  T.same_list(strikes_after({ "smash" }), { 0 })
end

-- The Returns that win each Achievement about the last one, and how many Rallies won so it takes.
local WINNING = {
  off_the_rim = { { CYAN, "side" }, rallies = 1 },
  extinguisher = { { ORANGE, "smash" }, { CYAN, "block" }, rallies = 1 },
  three_strikes = { { CYAN, "smash" }, rallies = 3 },
}

-- How often the Achievement with this id is earned by the Rallies of `WINNING`, each ended by `finish(game, ball)`.
local function times_won(id, finish)
  local game, ball = in_rally()
  for i = 1, WINNING[id].rallies do
    if i > 1 then ball = next_serve(game) end
    for _, each in ipairs(WINNING[id]) do play_return(game, ball, each[1], each[2]) end
    finish(game, ball)
  end
  return game:times(id)
end

tests["a Ball the opponent was the last to return wins none of them, one the player's Shield sent back included"] = function()
  for id in pairs(WINNING) do
    T.equal(times_won(id, function(game, ball) leave(game, ball, ORANGE) end), 1, id)
    for _, kind in ipairs({ "plain", "smash", "block", "side" }) do
      local times = times_won(id, function(game, ball)
        play_return(game, ball, ORANGE, kind)
        shield_save(game, ball, CYAN)
        leave(game, ball, ORANGE)
      end)
      T.equal(times, 0, id .. " after a " .. kind)
    end
  end
end

tests["the player's own last Return still counts after a Shield save"] = function()
  for id in pairs(WINNING) do
    local times = times_won(id, function(game, ball)
      shield_save(game, ball, ORANGE)
      shield_save(game, ball, CYAN)
      leave(game, ball, ORANGE)
    end)
    T.equal(times, 1, id)
  end
end

tests["with two Balls, the last Return is that of the Ball that leaves last, whichever was returned last"] = function()
  for id in pairs(WINNING) do
    for wins, left_last in pairs({ [1] = "the one", [0] = "the other" }) do
      local times = times_won(id, function(game, one)
        local other = split(game, one, CYAN)
        play_return(game, other, CYAN, "plain")
        local first, last = one, other
        if left_last == "the one" then first, last = other, one end
        leave(game, first, ORANGE, "lost_ball")
        leave(game, last, ORANGE)
      end)
      T.equal(times, wins, id .. " as " .. left_last .. " leaves last")
    end
  end
end

tests["two Balls that leave in one step are a Lost Ball and then the one that counts"] = function()
  for id in pairs(WINNING) do
    for lead, wins in pairs({ [1] = 0, [2] = 1 }) do
      local times = times_won(id, function(game, one)
        local other = split(game, one, CYAN)
        play_return(game, other, CYAN, "plain")
        game.session.balls = lead == 1 and { one, other } or { other, one }
        put(one, 15, 8, 20)
        leave(game, other, ORANGE)
      end)
      T.equal(times, wins, id)
    end
  end
end

return tests
