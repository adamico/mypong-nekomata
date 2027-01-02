-- A Match's rules: Points, Serves left, Extra Serves and who wins.

local Match = require("src.match")
local T = require("tests.support")

local CYAN, ORANGE = T.CYAN, T.ORANGE

local tests = {}

-- Plays Misses that keep the Points level: each player in turn misses after the other made one Return.
local function level_misses(match, count)
  for i = 1, count do
    if i % 2 == 1 then match:ball_left(ORANGE, { 1, 0 }) else match:ball_left(CYAN, { 0, 1 }) end
  end
end

-- Uses up every Serve with the Points level, so the next Serve is an Extra Serve.
local function to_extra_serve(match)
  level_misses(match, 8)
  match:ball_left(CYAN, { 2, 1 })
end

tests["a Match starts at zero, with nine Serves left"] = function()
  local match = Match.new()
  T.same_list(match:points(), { 0, 0 })
  T.equal(match.serves_left, 9)
  T.equal(match.winner, nil)
  T.equal(match:is_extra_serve(), false)
end

tests["a Miss pays the full rate to the opponent, half to the player who missed, and uses a Serve"] = function()
  local match = Match.new()
  local outcome = match:ball_left(ORANGE, { 3, 2 })
  T.equal(outcome.ace, false)
  T.same_list(outcome.earned, { 30, 10 })
  T.same_list(match:points(), { 30, 10 })
  T.equal(match.serves_left, 8)
end

tests["a Lost Ball pays the opponent the bonus and uses no Serve, even in an Extra Serve"] = function()
  local match = Match.new()
  T.same_list(match:lost_ball(CYAN).earned, { 0, 50 })
  T.same_list(match:points(), { 0, 50 })
  T.equal(match.serves_left, 9)
  match = Match.new()
  to_extra_serve(match)
  match:lost_ball(ORANGE)
  T.equal(match.winner, nil, "the Rally goes on")
  match:ball_left(ORANGE, { 1, 1 })
  T.equal(match.winner, CYAN)
end

tests["an Ace pays the bonus to the server and uses no Serve"] = function()
  local match = Match.new()
  local outcome = match:ball_left(CYAN, { 0, 0 })
  T.equal(outcome.ace, true)
  T.same_list(outcome.earned, { 0, 50 })
  T.equal(match.serves_left, 9)
end

tests["the last Serve ends the Match, and the player with more Points wins"] = function()
  local match = Match.new()
  level_misses(match, 8)
  match:ball_left(CYAN, { 1, 4 })
  T.equal(match.serves_left, 0)
  T.equal(match.winner, ORANGE)
  T.equal(match:is_extra_serve(), false)
end

tests["Points level when no Serves are left bring an Extra Serve"] = function()
  local match = Match.new()
  to_extra_serve(match)
  T.equal(match.serves_left, 0)
  T.equal(match.winner, nil)
  T.equal(match:is_extra_serve(), true)
end

tests["an Extra Serve that leaves the Points level brings another"] = function()
  local match = Match.new()
  to_extra_serve(match)
  local outcome = match:ball_left(CYAN, { 2, 1 })
  T.same_list(outcome.earned, { 10, 10 })
  T.equal(match.winner, nil)
  T.equal(match:is_extra_serve(), true)
  T.equal(match.serves_left, 0)
end

tests["an Extra Serve that leaves a player ahead ends the Match"] = function()
  local match = Match.new()
  to_extra_serve(match)
  match:ball_left(ORANGE, { 1, 1 })
  T.equal(match.winner, CYAN)
end

tests["an Ace in an Extra Serve ends the Match"] = function()
  local match = Match.new()
  to_extra_serve(match)
  T.equal(match:ball_left(ORANGE, { 0, 0 }).ace, true)
  T.equal(match.winner, CYAN)
end

tests["Aces before the last Serve don't end the Match"] = function()
  local match = Match.new()
  for _ = 1, 20 do match:ball_left(CYAN, { 0, 0 }) end
  T.equal(match.winner, nil)
  T.equal(match.serves_left, 9)
  T.equal(match:points()[ORANGE], 1000)
end

tests["Points have no upper limit"] = function()
  local match = Match.new()
  match:ball_left(ORANGE, { 1200, 0 })
  T.equal(match:points()[CYAN], 12000)
end

tests["only the Match changes its Points"] = function()
  local match = Match.new()
  match:points()[CYAN] = 999
  T.same_list(match:points(), { 0, 0 })
end

tests["no Rally can end in a Match that is over"] = function()
  local match = Match.new()
  level_misses(match, 8)
  match:ball_left(CYAN, { 0, 1 })
  T.equal(pcall(match.ball_left, match, CYAN, { 0, 1 }), false)
end

return tests
