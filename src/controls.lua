-- Turns devices into each player's input for a frame. Everything that reads a device is here,
-- and everything else asks it.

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
  one_player = input.KEY_1, two_players = input.KEY_2, playground = input.KEY_3, cpu_level = input.KEY_D, title = input.KEY_X,
  help = input.KEY_H,
}

-- The Playground's own controls, by the names src/playground.lua gives them, in the order they act.
local PLAYGROUND = {
  { "cyan_side", input.KEY_1 }, { "orange_side", input.KEY_2 }, { "serve_again", input.KEY_R },
  { "faster", input.KEY_EQUAL }, { "slower", input.KEY_MINUS }, { "cpu_level", input.KEY_D },
  { "hitboxes", input.KEY_H }, { "title", input.KEY_X },
}

-- What moves through the menus. Enter isn't here: it opens Nekomata's pause menu.
local MENU = {
  up = { input.KEY_UP, input.KEY_W }, down = { input.KEY_DOWN, input.KEY_S },
  left = { input.KEY_LEFT }, right = { input.KEY_RIGHT },
  confirm = { input.KEY_SPACE },
}

-- The keys to show in a prompt for each of these controls, as src/prompt.lua draws them.
local PROMPTS = {
  one_player = { "1" }, two_players = { "2" }, playground = { "3" }, cpu_level = { "D" }, title = { "X" },
  help = { "H" },
  menu_move = { "up", "down" }, menu_change = { "left", "right" }, confirm = { "Space" },
  move = { "W", "S" }, fire = { "Space" },
  cyan_side = { "1" }, orange_side = { "2" }, serve_again = { "R" }, speed = { "-", "+" }, hitboxes = { "H" },
}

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

-- What to press for a control, for `Prompt.draw`.
function Controls.prompt(control)
  return PROMPTS[control]
end

-- Did a player of these sides just press Fire? For the screens around a Session.
function Controls.fire_pressed(sides)
  if has_lone_player(sides) then return any(WHOLE_KEYBOARD.fire, input.key_pressed) end
  for _, keys in ipairs(SHARED_KEYBOARD) do
    if any(keys.fire, input.key_pressed) then return true end
  end
  return false
end

-- What was just chosen on a screen around a Session, or nil.
---@return "one_player"|"two_players"|"playground"|"cpu_level"|"title"|"help"|nil
function Controls.chosen()
  for choice, key in pairs(CHOICES) do
    if input.key_pressed(key) then return choice end
  end
end

-- The Playground's own controls just pressed, for `Playground.control`.
---@return string[]
function Controls.playground()
  local pressed = {}
  for _, control in ipairs(PLAYGROUND) do
    if input.key_pressed(control[2]) then table.insert(pressed, control[1]) end
  end
  return pressed
end

local function pressed_way(back, on)
  return (any(on, input.key_pressed) and 1 or 0) - (any(back, input.key_pressed) and 1 or 0)
end

-- What was just asked of a menu.
---@return TitleMenu.Input
function Controls.menu()
  return {
    move = pressed_way(MENU.up, MENU.down), change = pressed_way(MENU.left, MENU.right),
    confirm = any(MENU.confirm, input.key_pressed), choice = Controls.chosen(),
  }
end

-- Each player's input now: cyan's, then orange's, idle for a side no player plays. A new table
-- every time, which the caller may keep.
---@param sides Session.Side[]
---@return Paddle.Input[]
function Controls.read(sides)
  local inputs, lone = {}, has_lone_player(sides)
  for player, who in ipairs(sides) do
    if who == "player" then
      inputs[player] = read_keys(lone and WHOLE_KEYBOARD or SHARED_KEYBOARD[player])
    else
      inputs[player] = { dir = 0, fire = false }
    end
  end
  return inputs
end

return Controls
