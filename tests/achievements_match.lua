-- The Achievements about a whole Match, each earned or not as it ends, through the Session's step.

local Adaptive = require("src.adaptive")
local AchievementSupport = require("tests.achievement_support")
local Ball = require("src.ball")
local T = require("tests.support")

local tests = {}

local PRO, CHAMPION = 3, 4
local CYAN, ORANGE = T.CYAN, T.ORANGE
local CYAN_WINS, ORANGE_WINS = AchievementSupport.won_by(CYAN), AchievementSupport.won_by(ORANGE)

-- The inputs of a Rally in which `player` keeps out of the Serve's way.
local function aced(player)
  return function(session)
    local inputs = { { dir = 0, fire = false }, { dir = 0, fire = false } }
    inputs[player].dir = session.balls[1].z > 0 and -1 or 1
    return inputs
  end
end

-- Plays on to the next Serve, which `player` Smashes or Blocks.
---@param kind "smash"|"block"
local function stroke(game, player, kind)
  game:until_event("served", CYAN_WINS)
  game:play_return(game.session.balls[1], player, kind)
end

-- A second Ball, already past `player`'s Paddle, in the Rally that starts next.
local function lose_ball(game, player)
  local side = player == CYAN and -1 or 1
  game:until_event("served", CYAN_WINS)
  table.insert(game.session.balls, Ball.new({ x = side * 15.5, vx = side * 7.5 }))
  T.equal(game:until_event("lost_ball", CYAN_WINS).player, player, "who lost the Ball")
end

tests["winning a Match with no Ball past the player earns Spotless, as it ends"] = function()
  local game = AchievementSupport.start({ serves = 2 })
  game:until_event("miss", CYAN_WINS)
  T.equal(game:times("spotless"), 0, "before the end")
  game:play_match(CYAN)
  T.equal(game:times("spotless"), 1)
end

tests["a Miss, an Ace or a Lost Ball against the player spoils Spotless for that Match"] = function()
  for past, spoil in pairs({
    miss = function(game) T.equal(game:until_event("miss", ORANGE_WINS).player, CYAN) end,
    ace = function(game) T.equal(game:until_event("ace", aced(CYAN)).player, CYAN) end,
    ["lost ball"] = function(game) lose_ball(game, CYAN) end,
  }) do
    local game = AchievementSupport.start() -- all nine Serves, to win back an Ace's Points
    spoil(game)
    game:play_match(CYAN)
    T.equal(game:times("spotless"), 0, "after a " .. past)
  end
end

tests["what goes past the CPU opponent leaves Spotless alone"] = function()
  local game = AchievementSupport.start({ serves = 2 })
  game.session.serve_to = 1
  T.equal(game:until_event("ace", aced(ORANGE)).player, ORANGE)
  lose_ball(game, ORANGE)
  game:play_match(CYAN)
  T.equal(game:times("spotless"), 1)
end

tests["the CPU opponent's own Match without a Ball past it earns nobody Spotless"] = function()
  local game = AchievementSupport.start({ serves = 2 })
  game:play_match(ORANGE)
  T.equal(game:times("spotless"), 0)
end

tests["winning a Match without a Smash of the player's earns Cold Hands, whatever else they or the CPU opponent play"] = function()
  local game = AchievementSupport.start({ serves = 4 })
  stroke(game, CYAN, "block")
  game:until_event("miss", CYAN_WINS)
  stroke(game, ORANGE, "smash")
  game:until_event("miss", CYAN_WINS)
  T.equal(game:times("cold_hands"), 0, "before the end")
  game:play_match(CYAN)
  T.equal(game:times("cold_hands"), 1)
end

tests["one Smash of the player's spoils Cold Hands for that Match, a Catch let go of as one too"] = function()
  for what, smash in pairs({
    ["a Smash"] = function(game, ball) game:play_return(ball, CYAN, "smash") end,
    ["a Catch"] = function(game, ball) T.equal(game:catch_and_let_go(ball, CYAN, 1, true).kind, "smash") end,
  }) do
    local game = AchievementSupport.start({ serves = 3 })
    game:until_event("served", CYAN_WINS)
    smash(game, game.session.balls[1])
    game:play_match(CYAN)
    T.equal(game:times("cold_hands"), 0, "after " .. what)
  end
end

tests["a Match lost without a Smash doesn't earn Cold Hands"] = function()
  local game = AchievementSupport.start({ serves = 2 })
  game:play_match(ORANGE)
  T.equal(game:times("cold_hands"), 0)
end

-- A Match that ends with these Points, cyan's first: its last one is an Ace, for whoever is to have more.
local function end_with(points)
  local game = AchievementSupport.start()
  local match, winner = game.session.match, points[CYAN] > points[ORANGE] and CYAN or ORANGE
  for player = CYAN, ORANGE do
    local before = points[player] - (player == winner and 50 or 0)
    for _ = 1, before // 50 do match:lost_ball(3 - player) end
    local returns = before % 50 // 10
    if returns > 0 then match:ball_left(3 - player, { [player] = returns, [3 - player] = 0 }) end
  end
  match.serves_left = 0
  game.session.serve_to = winner == CYAN and 1 or -1
  game:until_event("ace", aced(3 - winner))
  T.equal(game:times("four_figures"), 0, "before the end")
  local finished = game:until_event("finished", CYAN_WINS)
  T.same_list(finished.points, points, "the Points")
  return game
end

tests["finishing a Match with 1,000 Points earns Four Figures, won or lost"] = function()
  for _, points in ipairs({ { 1000, 200 }, { 1000, 1100 } }) do
    T.equal(end_with(points):times("four_figures"), 1, table.concat(points, " to "))
  end
end

tests["990 Points don't earn Four Figures, nor do the CPU opponent's 1,000"] = function()
  for _, points in ipairs({ { 990, 200 }, { 990, 1000 } }) do
    T.equal(end_with(points):times("four_figures"), 0, table.concat(points, " to "))
  end
end

tests["beating the Champion earns Dethroned, on either side"] = function()
  for player, sides in ipairs({ { "player", "cpu" }, { "cpu", "player" } }) do
    local game = AchievementSupport.start({ sides = sides, level = CHAMPION, serves = 1 })
    game:play_match(player)
    T.equal(game:times("dethroned"), 1)
  end
end

tests["a Champion that wins isn't dethroned"] = function()
  local game = AchievementSupport.start({ level = CHAMPION, serves = 1 })
  game:play_match(ORANGE)
  T.equal(game:times("dethroned"), 0)
end

tests["beating Pro, or Adaptive while it plays as a Champion, doesn't earn Dethroned"] = function()
  for _, options in ipairs({ { level = PRO, serves = 1 }, { level = Adaptive.LEVEL, skill = 3, serves = 1 } }) do
    local game = AchievementSupport.start(options)
    if options.skill then T.equal(game.cpu_sides.cpus[ORANGE]:strength().name, "CHAMPION") end
    game:play_match(CYAN)
    T.equal(game:times("dethroned"), 0, "at CPU level " .. options.level)
  end
end

return tests
