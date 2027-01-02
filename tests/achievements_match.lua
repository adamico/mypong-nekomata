-- The Achievements about a whole Match, each earned or not as it ends, through the Session's step.

local AchievementSupport = require("tests.achievement_support")
local Ball = require("src.ball")
local T = require("tests.support")

local tests = {}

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

return tests
