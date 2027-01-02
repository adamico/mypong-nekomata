-- The Achievements the player has: unlocked once, and kept from one visit to the next.

local AchievementBook = require("src.achievement_book")
local AchievementRules = require("src.achievement_rules")
local AchievementSupport = require("tests.achievement_support")
local Adaptive = require("src.adaptive")
local Library = require("libraries.achievements")
local Online = require("src.online")
local Saved = require("src.saved")
local Scenes = require("src.scenes")
local Devices = require("src.devices")
local T = require("tests.support")

local tests = {}

local GAME_AND_MATCH = require("src.achievements.game_and_match")
local REGULAR = require("src.achievements.regular")

local RULES = Online.SETTINGS.rules

-- Runs `test(visit)` on a stand-in for Nekomata's saved file. `visit(raw)` starts the game with what's in it, or with
-- `raw` if that's given, and returns its state. `times_saved()` is how often the file was written. Game and Match is the
-- only Achievement there is.
local function with_file(test)
  local real, file, times = neko, nil, 0
  local function save(saved)
    file, times = {}, times + 1
    for name, value in pairs(saved) do file[name] = value end -- what changes later isn't in the file
  end
  neko = setmetatable({ load = function() return file end, save = save }, { __index = real })
  local function visit(raw)
    file = raw or file
    local state = { time = 0, saved = Saved.load(), devices = Devices.new() }
    state.online = Online.new(state.saved)
    state.started = AchievementBook.start(state)
    return state
  end
  local ok, message = pcall(AchievementSupport.with_list, { GAME_AND_MATCH }, function() test(visit, function() return times end) end)
  neko = real
  if not ok then error(message, 0) end
end

local WON = { { type = "finished", winner = T.CYAN, points = { 30, 20 }, highscore = 30 } }

-- A one-player Match that the player wins, its last step alone.
local function win_match(state)
  local game = AchievementSupport.start()
  state.achievement_rules, state.cpu_sides = AchievementRules.new(game.session), game.cpu_sides
  if AchievementBook.react(state, WON) then Saved.store(state.saved) end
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
      T.ok(state.started, "it's still to be stored")
      T.equal(Library.next_unlocked(state.achievements).id, "many")
      state.saved.achievements.counts.many = 10
      Saved.store(state.saved)
      T.equal(visit().started, false, "on the next visit there's nothing new to store")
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

-- Enters a one-player Match, on a Rally that's just been served.
local function enter_rally(state)
  state.setup = { kind = "match", sides = { "player", "cpu" } }
  Scenes:change(state, "play")
  state.session.phase = "rally"
end

-- Plays on with the Ball here, flying at cyan's end, for a moment.
local function send(state, x)
  local ball = state.session.balls[1]
  ball.x, ball.z, ball.vx, ball.vz = x, 0, -9, 0
  for _ = 1, 20 do Scenes:update(state, 1 / 60) end
end
local function return_ball(state) send(state, -13) end
local function miss_ball(state) send(state, -15.5) end -- it starts past the Paddle

tests["Regular's count is saved after each Rally, so an abandoned Match's counts too"] = function()
  with_file(function(visit, times_saved)
    AchievementSupport.with_list({ REGULAR }, function()
      for _, level in ipairs({ 1, Adaptive.LEVEL }) do -- an Adaptive one saves what it learnt in the same step
        local state = visit({ cpu_level = level })
        enter_rally(state)
        return_ball(state)
        return_ball(state)
        local before = times_saved()
        miss_ball(state)
        T.equal(times_saved() - before, 1, "times saved at CPU level " .. level)
        local later = visit()
        T.equal(later.achievements.counts.regular, 2, "on the next visit")
        enter_rally(later)
        return_ball(later)
        miss_ball(later)
        T.equal(visit().achievements.counts.regular, 3, "after another Match")
      end
    end)
  end)
end

tests["leaving a Match in mid-Rally saves Regular's count, so that the list and the file agree"] = function()
  with_file(function(visit, times_saved)
    AchievementSupport.with_list({ REGULAR }, function()
      local state = visit()
      enter_rally(state)
      return_ball(state)
      local before = times_saved()
      Scenes:change(state, "title")
      T.equal(state.achievements.counts.regular, 1, "on the list")
      T.equal(visit().achievements.counts.regular, 1, "on the next visit")
      T.equal(times_saved() - before, 1, "times saved")
      enter_rally(state)
      Scenes:change(state, "title")
      T.equal(times_saved() - before, 1, "times saved after a Match with no Return")
    end)
  end)
end

tests["the 1,000th Return unlocks Regular, and is saved at once"] = function()
  with_file(function(visit)
    AchievementSupport.with_list({ REGULAR }, function()
      local state = visit({ achievements = { counts = { regular = 998 } } })
      enter_rally(state)
      return_ball(state)
      T.equal(AchievementBook.count(state.saved), 0, "at 999")
      return_ball(state)
      T.equal(AchievementBook.count(visit().saved), 1)
    end)
  end)
end

return tests
