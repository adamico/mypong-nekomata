-- The help's page on gamepads, as src/gamepads.lua reads them. It names the buttons of the gamepad
-- in use, or an Xbox gamepad's.

local Colours = require("src.colours")
local Controls = require("src.controls")

local function buttons(...)
  local controls = { ... }
  return function(devices)
    local keys = {}
    for i, control in ipairs(controls) do
      if i > 1 then table.insert(keys, "or") end
      table.insert(keys, Controls.gamepad_prompt(devices, control))
    end
    return keys
  end
end

return {
  title = "GAMEPADS",
  { heading = "In a Match" },
  { keys = buttons("move"), words = "Move, on the d-pad or the left stick" },
  { keys = buttons("fire", "trigger"), words = "Fire: hold to Twist, let go to Swing" },
  { keys = { { "Start" } }, words = "Pause: volumes, back to title" },
  { heading = "In the menus" },
  { keys = buttons("menu_move"), words = "Move, and left or right to change" },
  { keys = buttons("confirm", "title", "leaderboard"), words = "Choose, back, or online top 10" },
  { heading = "Two players", colour = Colours.YELLOW },
  { words = "The first gamepad pressed is orange, the second cyan." },
  { words = "A side with no gamepad keeps its keys." },
}
