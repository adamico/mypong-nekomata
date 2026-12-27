-- Which device plays which side, and which is in use.

local Devices = require("src.devices")
local T = require("tests.support")

local tests = {}

local TWO_PLAYERS = { "player", "player" }

-- The devices after some frames, each given as the gamepads that have joined: by number, whether
-- one of its buttons was just pressed.
local function after(...)
  local devices = Devices.new()
  for _, gamepads in ipairs({ ... }) do Devices.update(devices, gamepads, false) end
  return devices
end

-- What plays a side, in words.
local function in_words(plays)
  local words = {}
  if plays.keyboard then table.insert(words, plays.keyboard .. " keyboard") end
  for _, number in ipairs(plays.gamepads) do table.insert(words, "gamepad " .. number) end
  return table.concat(words, ", ")
end

local function expect(devices, sides, cyan, orange)
  T.equal(in_words(Devices.playing(devices, sides, T.CYAN)), cyan, "cyan")
  T.equal(in_words(Devices.playing(devices, sides, T.ORANGE)), orange, "orange")
end

tests["two players with no gamepad share the keyboard"] = function()
  expect(after({}), TWO_PLAYERS, "shared keyboard", "shared keyboard")
end

tests["the first gamepad pressed takes orange, and the keyboard keeps cyan"] = function()
  expect(after({ [1] = true }), TWO_PLAYERS, "shared keyboard", "gamepad 1")
end

tests["the second gamepad pressed takes cyan, whatever its number"] = function()
  expect(after({ [1] = true }, { [1] = false, [2] = true }), TWO_PLAYERS, "gamepad 2", "gamepad 1")
  expect(after({ [2] = true }, { [2] = false, [1] = true }), TWO_PLAYERS, "gamepad 1", "gamepad 2")
end

tests["two gamepads first pressed together take a side each"] = function()
  expect(after({ [1] = true, [2] = true }), TWO_PLAYERS, "gamepad 2", "gamepad 1")
end

tests["a gamepad that disconnects gives its side back to the keyboard, and the other keeps its own"] = function()
  local both = { [1] = true, [2] = true }
  expect(after(both, { [2] = false }), TWO_PLAYERS, "gamepad 2", "shared keyboard")
  expect(after(both, { [1] = false }), TWO_PLAYERS, "shared keyboard", "gamepad 1")
end

tests["a gamepad that returns takes its side again, even under another number"] = function()
  local both, orange_gone = { [1] = true, [2] = true }, { [2] = false }
  expect(after(both, orange_gone, { [1] = true, [2] = false }), TWO_PLAYERS, "gamepad 2", "gamepad 1")
  expect(after(both, orange_gone, { [2] = false, [3] = true }), TWO_PLAYERS, "gamepad 2", "gamepad 3")
end

tests["a third gamepad takes no side until one is free and it is pressed"] = function()
  local both = { [1] = true, [2] = true }
  local three, left = { [1] = false, [2] = false, [3] = true }, { [2] = false, [3] = false }
  expect(after(both, three), TWO_PLAYERS, "gamepad 2", "gamepad 1")
  expect(after(both, three, left), TWO_PLAYERS, "gamepad 2", "shared keyboard")
  expect(after(both, three, left, { [2] = false, [3] = true }), TWO_PLAYERS, "gamepad 2", "gamepad 3")
end

tests["a lone player plays on the whole keyboard and any gamepad, on either side"] = function()
  local devices = after({ [1] = true, [3] = true })
  expect(devices, { "player", "cpu" }, "whole keyboard, gamepad 1, gamepad 3", "")
  expect(devices, { "cpu", "player" }, "", "whole keyboard, gamepad 1, gamepad 3")
  expect(after({}), { "player", "empty" }, "whole keyboard", "")
end

tests["the device in use is the one pressed last, and the keyboard once its gamepad is gone"] = function()
  local devices = Devices.new()
  local function in_use_after(gamepads, key_pressed)
    Devices.update(devices, gamepads, key_pressed)
    return devices.in_use
  end
  T.equal(in_use_after({}, false), "keyboard", "before any press")
  T.equal(in_use_after({ [1] = true }, false), 1, "after a gamepad")
  T.equal(in_use_after({ [1] = false }, false), 1, "while nothing is pressed")
  T.equal(in_use_after({ [1] = false, [2] = true }, false), 2, "after another gamepad")
  T.equal(in_use_after({ [1] = false, [2] = false }, true), "keyboard", "after a key")
  T.equal(in_use_after({ [1] = true, [2] = false }, false), 1, "after the first gamepad again")
  T.equal(in_use_after({ [2] = false }, false), "keyboard", "once it disconnects")
end

return tests
