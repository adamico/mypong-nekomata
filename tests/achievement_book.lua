-- The Achievements the player has: unlocked once, and kept from one visit to the next.

local AchievementBook = require("src.achievement_book")
local AchievementRules = require("src.achievement_rules")
local AchievementSupport = require("tests.achievement_support")
local Library = require("libraries.achievements")
local Online = require("src.online")
local Saved = require("src.saved")
local Scenes = require("src.scenes")
local Devices = require("src.devices")
local T = require("tests.support")

local tests = {}

local GAME_AND_MATCH = require("src.achievements.game_and_match")

local RULES = Online.SETTINGS.rules

-- Runs `test(visit)` on a stand-in for Nekomata's saved file. `visit(raw)` starts the game with what's in it, or with
-- `raw` if that's given, and returns its state. Game and Match is the only Achievement there is.
local function with_file(test)
  local real, file = neko, nil
  neko = setmetatable({ load = function() return file end, save = function(saved) file = saved end }, { __index = real })
  local function visit(raw)
    file = raw or file
    local state = { time = 0, saved = Saved.load(), devices = Devices.new() }
    state.online = Online.new(state.saved)
    AchievementBook.start(state)
    return state
  end
  local ok, message = pcall(AchievementSupport.with_list, { GAME_AND_MATCH }, function() test(visit) end)
  neko = real
  if not ok then error(message, 0) end
end

local WON = { { type = "finished", winner = T.CYAN, points = { 30, 20 }, highscore = 30 } }

-- A one-player Match that the player wins, its last step alone.
local function win_match(state)
  local game = AchievementSupport.start()
  state.achievement_rules, state.cpu_sides = AchievementRules.new(game.session), game.cpu_sides
  AchievementBook.react(state, WON)
end

tests["an Achievement is unlocked once, and the next visit has it"] = function()
  with_file(function(visit)
    local state = visit()
    T.equal(AchievementBook.count(state.saved), 0)
    win_match(state)
    T.equal(AchievementBook.count(state.saved), 1)
    T.equal(Library.next_unlocked(state.achievements).id, "game_and_match")
    win_match(state)
    T.equal(Library.next_unlocked(state.achievements), nil, "a second win")
    local later = visit()
    T.equal(AchievementBook.count(later.saved), 1, "on the next visit")
    T.ok(later.achievements.unlocked.game_and_match)
    T.equal(Library.next_unlocked(later.achievements), nil, "it isn't new any more")
  end)
end

tests["what's damaged is dropped, and the rest is kept"] = function()
  with_file(function(visit)
    for _, damaged in ipairs({ "junk", 5, true, { unlocked = 3, counts = "many" }, { unlocked = { game_and_match = "yes", [7] = true } } }) do
      local state = visit({ rules = RULES, highscore = 235, cpu_level = 4, achievements = damaged })
      T.equal(AchievementBook.count(state.saved), 0, "with " .. neko.dump(damaged))
      T.equal(state.saved.highscore, 235)
      T.equal(state.saved.cpu_level, 4)
    end
    local state = visit({ achievements = { unlocked = { game_and_match = true }, counts = "many" } })
    T.equal(AchievementBook.count(state.saved), 1, "with damaged counts")
  end)
end

tests["they stay when the Highscore is dropped for its rules version"] = function()
  with_file(function(visit)
    local state = visit({ rules = RULES - 1, highscore = 235, achievements = { unlocked = { game_and_match = true } } })
    T.equal(state.saved.highscore, 0)
    T.equal(AchievementBook.count(state.saved), 1)
  end)
end

tests["an Achievement of a later version is kept, and doesn't count"] = function()
  with_file(function(visit)
    local state = visit({ achievements = { unlocked = { from_later = true } } })
    T.equal(AchievementBook.count(state.saved), 0)
    win_match(state)
    T.ok(visit().saved.achievements.unlocked.from_later)
  end)
end

tests["one that an update unlocks is still to be told"] = function()
  local many = { id = "many", name = "Many", how = "Do it often", goal = 10, on = {} }
  with_file(function(visit)
    AchievementSupport.with_list({ many }, function()
      local state = visit({ achievements = { counts = { many = 12 } } })
      T.equal(AchievementBook.count(state.saved), 1)
      T.equal(Library.next_unlocked(state.achievements).id, "many")
    end)
  end)
end

tests["a Match won on the Court is in the file by its end screen, and a two-player one isn't"] = function()
  for _, case in ipairs({ { "cpu", 1 }, { "player", 0 } }) do
    with_file(function(visit)
      local state = visit()
      state.setup = { kind = "match", sides = { "player", case[1] } }
      Scenes:change(state, "play")
      local session = state.session
      session.phase, session.match.serves_left, session.rally.returns = "rally", 1, { 1, 0 }
      local ball = session.balls[1]
      ball.x, ball.z, ball.vx, ball.vz = 30, 0, 9, 0 -- past orange
      for _ = 1, 200 do
        if state.scene ~= "match_end" then Scenes:update(state, 1 / 60) end
      end
      T.equal(state.scene, "match_end")
      T.equal(state.result.winner, T.CYAN)
      T.equal(AchievementBook.count(visit().saved), case[2], "against a " .. case[1])
    end)
  end
end

return tests
