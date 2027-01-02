-- What earns an Achievement and what never does, through the Session's step. Those about one kind of feat have a file of their own.

local AchievementSupport = require("tests.achievement_support")
local T = require("tests.support")

local tests = {}

local CYAN, ORANGE = T.CYAN, T.ORANGE

tests["winning a one-player Match earns Game and Match, as it ends and not before"] = function()
  local game = AchievementSupport.start()
  local inputs = AchievementSupport.won_by(CYAN)
  while not game.session.match.winner do
    game:until_event("miss", inputs)
    T.equal(game:times("game_and_match"), 0)
  end
  game:until_event("finished", inputs)
  T.equal(game:times("game_and_match"), 1)
end

tests["it's the player's on either side"] = function()
  local game = AchievementSupport.start({ sides = { "cpu", "player" }, serves = 2 })
  game:play_match(ORANGE)
  T.equal(game:times("game_and_match"), 1)
end

tests["a Match the CPU opponent wins doesn't earn it"] = function()
  local game = AchievementSupport.start({ serves = 2 })
  game:play_match(ORANGE)
  T.equal(game:times("game_and_match"), 0)
end

tests["a Match left before its end doesn't earn it, however far ahead the player is"] = function()
  local game = AchievementSupport.start({ serves = 3 })
  for _ = 1, 2 do game:until_event("miss", AchievementSupport.won_by(CYAN)) end
  local points = game.session.match:points()
  T.ok(points[CYAN] > points[ORANGE], "the player should be ahead")
  T.equal(game:times("game_and_match"), 0)
end

tests["a two-player Match, Attract mode and the Playground earn nothing, whatever an Achievement asks for"] = function()
  local asks_little = { id = "little", name = "Little", how = "Return the Ball", on = {
    ["return"] = function() return true end, finished = function() return true end,
  } }
  AchievementSupport.with_list({ asks_little }, function()
    local one_player = AchievementSupport.start({ serves = 1 })
    one_player:play_match(CYAN)
    T.ok(#one_player.earned > 1, "a one-player Match does earn it")
    for _, case in ipairs({ { "match", "player", "player" }, { "attract", "cpu", "cpu" } }) do
      local game = AchievementSupport.start({ kind = case[1], sides = { case[2], case[3] }, serves = 1 })
      game:play_match(CYAN)
      T.same_list(game.earned, {}, case[1] .. " of " .. case[2])
    end
    local playground = AchievementSupport.start({ kind = "playground" })
    for _ = 1, 3 do playground:until_event("return", AchievementSupport.won_by(CYAN)) end
    T.same_list(playground.earned, {}, "the Playground")
  end)
end

tests["what an Achievement keeps of a Rally is gone at the next Serve, and what it keeps of the Match stays"] = function()
  local seen = {}
  local counts = { id = "counts", name = "Counts", how = "Count", on = {
    ["return"] = function(_, play)
      play.rally.returns, play.match.returns = (play.rally.returns or 0) + 1, (play.match.returns or 0) + 1
    end,
    miss = function(_, play) table.insert(seen, { rally = play.rally.returns, match = play.match.returns }) end,
  } }
  local other = { id = "other", name = "Other", how = "Keep its own", on = {
    miss = function(_, play) T.equal(play.match.returns, nil, "what another one keeps") end,
  } }
  AchievementSupport.with_list({ counts, other }, function()
    local game = AchievementSupport.start({ serves = 2 })
    game:until_event("miss", AchievementSupport.won_by(CYAN))
    local first = game.session.rally.length
    game:until_event("miss", AchievementSupport.won_by(CYAN))
    local second = game.session.rally.length
    T.same_list({ seen[1].rally, seen[1].match }, { first, first }, "the first Rally")
    T.same_list({ seen[2].rally, seen[2].match }, { second, first + second }, "the second")
  end)
end

return tests
