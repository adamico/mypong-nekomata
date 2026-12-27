-- The game's own item in Nekomata's pause menu: "Back to title" while there's a Session, its end
-- screen included. A Match left that way is abandoned, and changes no Highscore.

local Scenes = require("src.scenes")

local PauseMenu = {}

local LABEL = "Back to title"
local OFFERED_IN = { play = true, attract = true, match_end = true } -- by scene

-- Whether the item is there. It isn't in `State`, because Nekomata keeps the function it was given:
-- a live reload runs this file again, and the next frame gives it the new one.
local offered

-- It runs while the game is paused, between two frames.
local function go_to_title()
  Scenes:change(State, "title")
end

-- Once a frame, after the scenes.
function PauseMenu.update(state)
  local wanted = OFFERED_IN[state.scene] or false
  if wanted == offered then return end
  offered = wanted
  if wanted then neko.menu_item(LABEL, go_to_title) else neko.clear_menu_items() end
end

return PauseMenu
