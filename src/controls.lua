-- Turns devices into each player's input for a frame. Everything that reads a device is here,
-- and everything else asks it.

local Controls = {}

-- Two players on one keyboard (ADR-0019), read key by key: cyan, then orange.
local SHARED_KEYBOARD = {
  { up = input.KEY_W, down = input.KEY_S },
  { up = input.KEY_UP, down = input.KEY_DOWN },
}

local function read_keys(keys)
  local up, down = input.key_held(keys.up), input.key_held(keys.down)
  return { dir = (down and 1 or 0) - (up and 1 or 0), fire = false }
end

-- Each player's input now: cyan's, then orange's. A new table every time, which the caller may keep.
---@return Paddle.Input[]
function Controls.read()
  local inputs = {}
  for player, keys in ipairs(SHARED_KEYBOARD) do inputs[player] = read_keys(keys) end
  return inputs
end

return Controls
