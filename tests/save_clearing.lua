-- "Clear Save Data", chosen in Nekomata's pause menu: what it takes away stays away.

local AchievementBook = require("src.achievement_book")
local Activity = require("src.activity")
local CpuProgress = require("src.cpu_progress")
local Devices = require("src.devices")
local Leaderboard = require("libraries.leaderboard")
local Online = require("src.online")
local Saved = require("src.saved")
local SaveClearing = require("src.save_clearing")
local Scenes = require("src.scenes")
local T = require("tests.support")

local tests = {}

-- Runs `play(game)` on a stand-in for Nekomata's saved file, which starts as `file`. `game` has the `state`, the
-- `file` now, and `pause(meanwhile)`: a frame of play, a few drawn while paused, `meanwhile` among them, and one of play.
local function with_file(file, play)
  local real = neko
  local game = { file = file }
  neko = setmetatable({
    load = function() return game.file end,
    save = function(saved) if not game.blocked then game.file = saved end end,
  }, { __index = real })
  local function update()
    Activity.update(game.state.activity, false, 0, 0)
    SaveClearing.update(game.state)
  end
  local function draw()
    Activity.drawn(game.state.activity)
    SaveClearing.drawn(game.state)
  end
  function game.pause(meanwhile)
    update()
    for _ = 1, 3 do draw() end
    if meanwhile then meanwhile() end
    draw()
    update()
  end
  local ok, message = pcall(function()
    game.state = { time = 0, saved = Saved.load(), devices = Devices.new(), activity = Activity.new() }
    game.state.online = Online.new(game.state.saved)
    AchievementBook.start(game.state)
    play(game)
  end)
  neko = real
  if not ok then error(message, 0) end
end

local function kept()
  return { rules = Online.SETTINGS.rules, highscore = 235, cpu_level = 5, mouse_player = 1, adaptive = { skill = 2.5 } }
end

local function start_match(game)
  game.state.setup = { kind = "match", sides = { "player", "cpu" } }
  Scenes:change(game.state, "play")
end

tests["cleared save data doesn't come back with the next thing saved"] = function()
  with_file(kept(), function(game)
    game.pause(function() game.file = nil end)
    Saved.store(game.state.saved)
    T.equal(game.file.highscore, 0)
    T.equal(game.file.cpu_level, 2)
    T.equal(game.file.mouse_player, 0)
    T.equal(game.file.adaptive.skill, 1)
  end)
end

tests["cleared in the middle of a Match, what its CPU opponent had learnt doesn't come back after the Rally"] = function()
  with_file(kept(), function(game)
    start_match(game)
    game.pause(function() game.file = nil end)
    CpuProgress.react(game.state, { { type = "miss", player = T.CYAN } })
    Saved.store(game.state.saved)
    T.equal(game.file.adaptive.skill, 1)
    T.equal(game.state.cpu_sides.cpus[T.ORANGE].level, 2, "it now plays at the CPU level of a first visit")
  end)
end

tests["who the player is online is cleared too, and what the server was asked for them ends"] = function()
  with_file(kept(), function(game)
    Leaderboard.sign(game.state.online, "NEK")
    local closed = false
    game.state.online.phase, game.state.online.connection = "asking", { close = function() closed = true end }
    game.pause(function() game.file = nil end)
    T.ok(closed, "the connection should be closed")
    T.equal(game.state.online.player.posting, nil)
    T.equal(game.state.online.player.id, nil)
    T.equal(game.state.online.phase, "idle")
  end)
end

tests["the Achievements are cleared, in what the game holds as in the file"] = function()
  local file = kept()
  file.achievements = { unlocked = { game_and_match = true } }
  with_file(file, function(game)
    start_match(game)
    T.equal(AchievementBook.count(game.state.saved), 1)
    game.pause(function() game.file = nil end)
    T.equal(AchievementBook.count(game.state.saved), 0)
    AchievementBook.react(game.state, { { type = "finished", winner = T.CYAN, points = { 30, 20 } } })
    Saved.store(game.state.saved)
    T.ok(game.file.achievements.unlocked.game_and_match, "it can be earned again")
  end)
end

tests["cleared during a Match against the Champion, it goes on against Club, and winning it earns no Dethroned"] = function()
  for _, is_cleared in ipairs({ false, true }) do
    local file = kept()
    file.cpu_level = 4
    with_file(file, function(game)
      start_match(game)
      game.pause(function() if is_cleared then game.file = nil end end)
      AchievementBook.react(game.state, { { type = "finished", winner = T.CYAN, points = { 30, 20 } } })
      Saved.store(game.state.saved)
      T.equal(game.file.achievements.unlocked.dethroned, not is_cleared or nil)
    end)
  end
end

tests["a pause that clears nothing changes nothing"] = function()
  with_file(kept(), function(game)
    start_match(game)
    local cpu_sides = game.state.cpu_sides
    game.pause()
    T.equal(game.state.saved.highscore, 235)
    T.equal(game.state.cpu_sides, cpu_sides)
  end)
end

tests["where a browser keeps no saved data, a pause leaves the settings alone"] = function()
  with_file(nil, function(game)
    game.blocked = true
    game.state.saved.cpu_level = 4
    Saved.store(game.state.saved)
    game.pause()
    T.equal(game.state.saved.cpu_level, 4)
  end)
end

return tests
