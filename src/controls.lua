-- Turns devices into each player's input for a frame. Everything that reads a device is here, or in
-- src/mouse.lua and src/gamepads.lua for those, and everything else asks it. The `devices` it's given are
-- `State.devices`.

local Activity = require("src.activity")
local Devices = require("src.devices")
local Gamepads = require("src.gamepads")
local Mouse = require("src.mouse")

local Controls = {}

-- The engine's web build reports either Shift as the left one, so orange's Fire is both there.
local ORANGE_FIRE = neko.PLATFORM == "web" and input.KEY_LSHIFT or input.KEY_RSHIFT

-- Two players on one keyboard (ADR-0019), read key by key: cyan, then orange.
local SHARED_KEYBOARD = {
  { up = { input.KEY_W }, down = { input.KEY_S }, fire = { input.KEY_SPACE } },
  { up = { input.KEY_UP }, down = { input.KEY_DOWN }, fire = { ORANGE_FIRE } },
}

-- The whole keyboard, for a lone player to use with either hand.
local WHOLE_KEYBOARD = {
  up = { input.KEY_W, input.KEY_UP }, down = { input.KEY_S, input.KEY_DOWN },
  fire = { input.KEY_SPACE, input.KEY_LSHIFT, input.KEY_RSHIFT },
}

-- What the keys around a Session choose.
local CHOICES = {
  one_player = input.KEY_1, two_players = input.KEY_2, playground = input.KEY_3, cpu_level = input.KEY_D,
  mouse = input.KEY_0, leaderboard = input.KEY_L, achievements = input.KEY_A, help = input.KEY_H, title = input.KEY_X,
}

-- The Playground's own controls, by the names src/playground.lua gives them, in the order they act.
local PLAYGROUND = {
  { "cyan_side", input.KEY_1 }, { "orange_side", input.KEY_2 }, { "serve_again", input.KEY_R },
  { "faster", input.KEY_EQUAL }, { "slower", input.KEY_MINUS }, { "cpu_level", input.KEY_D },
  { "pickup", input.KEY_U }, { "hitboxes", input.KEY_H },
}

-- What moves through the menus. Enter isn't here: it opens Nekomata's pause menu.
local MENU = {
  up = { input.KEY_UP, input.KEY_W }, down = { input.KEY_DOWN, input.KEY_S },
  left = { input.KEY_LEFT }, right = { input.KEY_RIGHT },
  confirm = { input.KEY_SPACE },
}

-- The keys to show in a prompt for each of these controls, as src/prompt.lua draws them.
local PROMPTS = {
  one_player = { "1" }, two_players = { "2" }, playground = { "3" }, cpu_level = { "D" }, mouse = { "0" },
  leaderboard = { "L" }, achievements = { "A" }, help = { "H" }, title = { "X" },
  menu_move = { "up", "down" }, menu_change = { "left", "right" }, confirm = { "Space" },
  move = { "W", "S" }, fire = { "Space" },
  cyan_side = { "1" }, orange_side = { "2" }, serve_again = { "R" }, speed = { "-", "+" }, pickup = { "U" },
  hitboxes = { "H" },
}

local ALL_KEYS = {}
for name, key in pairs(input) do
  if name:find("^KEY_") then table.insert(ALL_KEYS, key) end
end

---@param sides Session.Side[]
local function has_lone_player(sides)
  return (sides[1] == "player") ~= (sides[2] == "player")
end

local function any(keys, is_down)
  for _, key in ipairs(keys) do
    if is_down(key) then return true end
  end
  return false
end

local function read_keys(keys)
  local up, down = any(keys.up, input.key_held), any(keys.down, input.key_held)
  return { dir = (down and 1 or 0) - (up and 1 or 0), fire = any(keys.fire, input.key_held) }
end

-- One frame, before anything asks: which gamepads there are, which device is in use, and whether
-- anyone's there.
function Controls.update(state)
  local gamepads, key_pressed = Gamepads.joined(), any(ALL_KEYS, input.key_pressed)
  Devices.update(state.devices, gamepads, key_pressed)
  local pressed = key_pressed or Mouse.used() or Gamepads.used(gamepads)
  Activity.update(state.activity, pressed, input.mouse())
end

-- What to press for a control on the device in use, for `Prompt.draw`. Nil when it's a gamepad and
-- the control only has a key.
function Controls.prompt(devices, control)
  if devices.in_use == "keyboard" then return PROMPTS[control] end
  return Controls.gamepad_prompt(devices, control)
end

-- The same, with the control's key when the gamepad in use has nothing for it.
function Controls.prompt_or_key(devices, control)
  return Controls.prompt(devices, control) or PROMPTS[control]
end

-- What to press for a control on the gamepad in use, or on any gamepad when none is.
function Controls.gamepad_prompt(devices, control)
  local in_use = devices.in_use
  return Gamepads.prompt(control, in_use ~= "keyboard" and in_use or nil)
end

-- Did a player of these sides just press Fire? For the screens around a Session.
---@param sides Session.Side[]
---@param mouse Mouse
function Controls.fire_pressed(devices, sides, mouse)
  if mouse:fire_pressed(sides) or Gamepads.fire_pressed(devices.joined) then return true end
  if has_lone_player(sides) then return any(WHOLE_KEYBOARD.fire, input.key_pressed) end
  for _, keys in ipairs(SHARED_KEYBOARD) do
    if any(keys.fire, input.key_pressed) then return true end
  end
  return false
end

-- What was just chosen by its key on a screen around a Session, or nil.
---@return "one_player"|"two_players"|"playground"|"cpu_level"|"mouse"|"leaderboard"|"achievements"|"help"|"title"|nil
function Controls.chosen()
  for choice, key in pairs(CHOICES) do
    if input.key_pressed(key) then return choice end
  end
end

local function pressed_way(back, on)
  return (any(on, input.key_pressed) and 1 or 0) - (any(back, input.key_pressed) and 1 or 0)
end

-- What was just asked of a menu, by its keys or any gamepad. A gamepad's back button chooses "title", and
-- its top one "leaderboard".
---@return TitleMenu.Input
function Controls.menu(devices)
  local asked = Gamepads.menu(devices.joined)
  return {
    move = util.clamp(asked.move + pressed_way(MENU.up, MENU.down), -1, 1),
    change = util.clamp(asked.change + pressed_way(MENU.left, MENU.right), -1, 1),
    confirm = asked.confirm or any(MENU.confirm, input.key_pressed), choice = Controls.chosen() or asked.choice,
  }
end

-- The Playground's own controls just pressed, for `Playground.control`. The way back to the title is
-- the menus', so a gamepad has it too.
---@return string[]
function Controls.playground(devices)
  local pressed = {}
  for _, control in ipairs(PLAYGROUND) do
    if input.key_pressed(control[2]) then table.insert(pressed, control[1]) end
  end
  if Controls.menu(devices).choice == "title" then table.insert(pressed, "title") end
  return pressed
end

-- One player's input from everything that plays their side.
---@param plays Devices.Playing
local function read_devices(player, plays)
  local read = Gamepads.read(plays.gamepads)
  if not plays.keyboard then return read end
  local keys = read_keys(plays.keyboard == "whole" and WHOLE_KEYBOARD or SHARED_KEYBOARD[player])
  return { dir = util.clamp(read.dir + keys.dir, -1, 1), fire = read.fire or keys.fire }
end

-- Each player's input now: cyan's, then orange's, idle for a side no player plays. A new table
-- every time, which the caller may keep.
---@param sides Session.Side[]
---@param mouse Mouse
---@param paddles Paddle[] where they are now
---@return Paddle.Input[]
function Controls.read(devices, sides, mouse, paddles)
  local inputs = {}
  for player in ipairs(sides) do
    inputs[player] = read_devices(player, Devices.playing(devices, sides, player))
  end
  mouse:add_to(inputs, sides, paddles)
  return inputs
end

return Controls
