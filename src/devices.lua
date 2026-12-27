-- Which device plays which side, and which one was used last. It reads no device: each frame it's
-- told which gamepads have joined. Its state is the table from `Devices.new`, kept in `State`.

local Devices = {}

local CYAN, ORANGE = 1, 2
Devices.MAX_GAMEPADS = 4 -- Nekomata's highest player number

-- The gamepads that have joined, by Nekomata's player number: was one of its buttons just pressed?
---@alias Devices.Gamepads table<integer, boolean>

---@class Devices
---@field gamepads table<integer, integer>  the gamepad that has each player's side
---@field joined integer[]  every gamepad that has joined
---@field in_use integer|"keyboard"  the one pressed last, for prompts to name its buttons
function Devices.new()
  return { gamepads = {}, joined = {}, in_use = "keyboard" }
end

-- One frame. A press gives a gamepad with no side the first free one, orange's before cyan's, and
-- a gamepad keeps its side until it disconnects (ADR-0019).
---@param joined Devices.Gamepads
---@param key_pressed boolean  was any key?
function Devices.update(devices, joined, key_pressed)
  local by_side, has_side = devices.gamepads, {}
  for _, player in ipairs({ CYAN, ORANGE }) do
    if joined[by_side[player]] == nil then by_side[player] = nil end
    if by_side[player] then has_side[by_side[player]] = true end
  end
  if key_pressed or joined[devices.in_use] == nil then devices.in_use = "keyboard" end
  devices.joined = {}
  for number = 1, Devices.MAX_GAMEPADS do
    if joined[number] ~= nil then table.insert(devices.joined, number) end
    if joined[number] then devices.in_use = number end
    if joined[number] and not has_side[number] then
      local free = not by_side[ORANGE] and ORANGE or not by_side[CYAN] and CYAN
      if free then by_side[free] = number end
    end
  end
end

---@class Devices.Playing
---@field keyboard? "shared"|"whole"  a side's own keys on the shared keyboard, or all of it
---@field gamepads integer[]

-- What plays a side. A lone player has everything. Of two, one has a gamepad of their own or, with
-- none, their side's keys.
---@param sides Session.Side[]
---@return Devices.Playing
function Devices.playing(devices, sides, player)
  if sides[player] ~= "player" then return { gamepads = {} } end
  if sides[CYAN] ~= sides[ORANGE] then return { keyboard = "whole", gamepads = devices.joined } end
  local own = devices.gamepads[player]
  return { keyboard = not own and "shared" or nil, gamepads = { own } }
end

return Devices
