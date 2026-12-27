-- "Clear Save Data", chosen in Nekomata's pause menu: what it takes away stays away.

local Activity = require("src.activity")
local CpuProgress = require("src.cpu_progress")
local Devices = require("src.devices")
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
    play(game)
  end)
  neko = real
  if not ok then error(message, 0) end
end

local function kept()
  return { highscore = 235, cpu_level = 5, mouse_player = 1, adaptive = { skill = 2.5 } }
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
