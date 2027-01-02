-- The end screen: what its keys start.

local AchievementBook = require("src.achievement_book")
local Activity = require("src.activity")
local Devices = require("src.devices")
local Online = require("src.online")
local Saved = require("src.saved")
local Scenes = require("src.scenes")
local T = require("tests.support")

local tests = {}

local TWO_PLAYERS = { kind = "match", sides = { "player", "player" } }

-- The end screen of a Match between two players, `shown` seconds in, for one frame with `key` just pressed.
-- Returns the state after it.
local function press(key, shown)
  local real = input
  local state = { time = 0, saved = Saved.from(nil), devices = Devices.new(), activity = Activity.new(), setup = TWO_PLAYERS }
  state.online = Online.new(state.saved)
  AchievementBook.start(state)
  Scenes:change(state, "play")
  state.result = { winner = T.CYAN, points = { 30, 20 } }
  Scenes:change(state, "match_end")
  state.shown = shown
  local function is_down(code) return code == real[key] end
  input = setmetatable({ key_held = is_down, key_pressed = is_down }, { __index = real })
  local ok, message = pcall(function() Scenes:update(state, 1 / 60) end)
  input = real
  if not ok then error(message, 0) end
  return state
end

tests["1, 2 and 3 start one player, two players and the Playground, whatever was played"] = function()
  for _, case in ipairs({
    { "KEY_1", "match", "player cpu" }, { "KEY_2", "match", "player player" }, { "KEY_3", "playground", "player cpu" },
  }) do
    local state = press(case[1], 0)
    T.equal(state.scene, "play", case[1])
    T.equal(state.session.kind, case[2])
    T.equal(table.concat(state.session.sides, " "), case[3])
    T.equal(state.result, nil, "the last Match's result")
  end
end

tests["Fire plays the same again, once the result has been seen"] = function()
  T.equal(press("KEY_SPACE", 0.3).scene, "match_end", "too soon")
  local state = press("KEY_SPACE", 1)
  T.equal(state.scene, "play")
  T.equal(table.concat(state.session.sides, " "), "player player")
end

tests["X goes back to the title and L to the online leaderboard, and the menus' other keys do nothing"] = function()
  T.equal(press("KEY_X", 0).scene, "title")
  T.equal(press("KEY_L", 0).scene, "leaderboard")
  for _, key in ipairs({ "KEY_D", "KEY_0", "KEY_H", "KEY_LEFT" }) do T.equal(press(key, 1).scene, "match_end", key) end
end

return tests
