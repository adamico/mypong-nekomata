-- Reads gamepads through Nekomata's actions. A gamepad goes by its player number there, which it
-- gets on its first press (`input.joined`). src/devices.lua says which side each one plays.

local Devices = require("src.devices")

local Gamepads = {}

-- Every action a gamepad has. The sticks and the d-pad are the directions.
local ACTIONS = {
  input.UP, input.DOWN, input.LEFT, input.RIGHT, input.BTN1, input.BTN2, input.BTN3, input.BTN4,
  input.L1, input.L2, input.R1, input.R2, input.SELECT,
}

local FIRE = { input.BTN1, input.R2 }
local CONFIRM, BACK, LEADERBOARD = { input.BTN1 }, { input.BTN2 }, { input.BTN3 }

-- What to show in a prompt for each control: a direction, or the action whose button to name, with
-- the label it has on an Xbox gamepad.
local PROMPTS = {
  move = { "up", "down" }, menu_move = { "up", "down" }, menu_change = { "left", "right" },
  fire = { { input.BTN1, "A" } }, trigger = { { input.R2, "RT" } },
  confirm = { { input.BTN1, "A" } }, title = { { input.BTN2, "B" } },
  leaderboard = { { input.BTN3, "Y" } },
}

local function any(gamepads, actions, is_down)
  for _, number in ipairs(gamepads) do
    for _, action in ipairs(actions) do
      if is_down(action, number) then return true end
    end
  end
  return false
end

-- The gamepads that have joined, and whether each was just pressed.
---@return Devices.Gamepads
function Gamepads.joined()
  local joined = {}
  for number = 1, Devices.MAX_GAMEPADS do
    if input.last_source(number) == input.SOURCE_GAMEPAD then
      joined[number] = any({ number }, ACTIONS, input.pressed)
    end
  end
  return joined
end

-- Was one of these just pressed?
---@param joined Devices.Gamepads
function Gamepads.used(joined)
  for _, pressed in pairs(joined) do
    if pressed then return true end
  end
  return false
end

local function way(gamepads, back, on, is_down)
  return (any(gamepads, { on }, is_down) and 1 or 0) - (any(gamepads, { back }, is_down) and 1 or 0)
end

-- A player's input from these gamepads, as one.
---@param gamepads integer[]
---@return Paddle.Input
function Gamepads.read(gamepads)
  return { dir = way(gamepads, input.UP, input.DOWN, input.held), fire = any(gamepads, FIRE, input.held) }
end

function Gamepads.fire_pressed(gamepads)
  return any(gamepads, FIRE, input.pressed)
end

-- What these gamepads just asked of a menu.
---@param gamepads integer[]
---@return TitleMenu.Input
function Gamepads.menu(gamepads)
  return {
    move = way(gamepads, input.UP, input.DOWN, input.pressed),
    change = way(gamepads, input.LEFT, input.RIGHT, input.pressed),
    confirm = any(gamepads, CONFIRM, input.pressed),
    choice = any(gamepads, BACK, input.pressed) and "title" or any(gamepads, LEADERBOARD, input.pressed) and "leaderboard" or nil,
  }
end

-- What to press for a control on a gamepad, named as on that one, or as on an Xbox gamepad with no
-- `number`. Nil for a control that only has a key.
---@param number? integer
function Gamepads.prompt(control, number)
  if not PROMPTS[control] then return nil end
  local keys = {}
  for i, key in ipairs(PROMPTS[control]) do
    keys[i] = type(key) == "string" and key or number and input.mapping_for(key[1], number) or key[2]
  end
  return keys
end

return Gamepads
