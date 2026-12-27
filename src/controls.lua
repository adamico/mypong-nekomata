-- Turns devices into each player's input for a frame. Everything that reads a device is here,
-- and everything else asks it.

local Controls = {}

-- The engine's web build reports either Shift as the left one, so orange's Fire is both there.
local ORANGE_FIRE = neko.PLATFORM == "web" and input.KEY_LSHIFT or input.KEY_RSHIFT

-- Two players on one keyboard (ADR-0019), read key by key: cyan, then orange.
local SHARED_KEYBOARD = {
  { up = input.KEY_W, down = input.KEY_S, fire = input.KEY_SPACE },
  { up = input.KEY_UP, down = input.KEY_DOWN, fire = ORANGE_FIRE },
}

local function read_keys(keys)
  local up, down = input.key_held(keys.up), input.key_held(keys.down)
  return { dir = (down and 1 or 0) - (up and 1 or 0), fire = input.key_held(keys.fire) }
end

-- What to call Fire in a prompt.
Controls.FIRE_NAME = "Space or Right Shift"

-- Did either player just press Fire? For the screens around a Session.
function Controls.fire_pressed()
  for _, keys in ipairs(SHARED_KEYBOARD) do
    if input.key_pressed(keys.fire) then return true end
  end
  return false
end

-- Each player's input now: cyan's, then orange's. A new table every time, which the caller may keep.
---@return Paddle.Input[]
function Controls.read()
  local inputs = {}
  for player, keys in ipairs(SHARED_KEYBOARD) do inputs[player] = read_keys(keys) end
  return inputs
end

return Controls
