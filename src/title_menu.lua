-- How the title's menu works: moving through its rows, choosing one, and changing a setting. Its
-- state is the `menu` table from `TitleMenu.new`, kept in `State`.

local TitleMenu = {}

TitleMenu.ROWS = require("src.title_rows")

local MOST_SHOWN = 7 -- rows at a time: the menu scrolls to the others

---@class TitleMenu.Input
---@field move integer    -1 up, 1 down
---@field change integer  -1 left, 1 right
---@field confirm boolean
---@field choice? string  what its key goes straight to

function TitleMenu.new()
  return { at = 1, first = 1 } -- the row it's at, and the first that shows
end

local function row_of(choice)
  for i, row in ipairs(TitleMenu.ROWS) do
    if row.choice == choice then return i end
  end
end

-- The `setup` of the kind of play that `choice` starts, or nil.
---@param choice? string
function TitleMenu.setup_of(choice)
  local row = TitleMenu.ROWS[row_of(choice)]
  return row and row.setup
end

-- The first and the last of the rows that show.
function TitleMenu.shown(menu)
  local first = menu.first or 1 -- nil in a menu from before it scrolled, after a live reload
  return first, math.min(first + MOST_SHOWN - 1, #TitleMenu.ROWS)
end

-- One frame's input. Returns the `scene` to go to, with the `setup` of a kind of play, or whether
-- a setting `changed` in `saved`, which is still to be stored, and the Sound effect to play, `sound`.
---@param input TitleMenu.Input
---@param saved Saved
function TitleMenu.step(menu, input, saved)
  local chosen = row_of(input.choice)
  menu.at = chosen or util.wrap(menu.at + input.move, 1, #TitleMenu.ROWS + 1)
  menu.first = util.clamp((TitleMenu.shown(menu)), menu.at - MOST_SHOWN + 1, menu.at)
  local row, confirmed = TitleMenu.ROWS[menu.at], chosen or input.confirm
  local sound = confirmed and "menu_confirm" or input.move ~= 0 and "menu_move" or nil
  if row.change then
    local by = confirmed and 1 or input.change
    if by ~= 0 then row.change(saved, by) end
    return { changed = by ~= 0, sound = sound or by ~= 0 and "menu_move" or nil }
  end
  if not confirmed then return { sound = sound } end
  return { scene = row.setup and "play" or row.scene, setup = row.setup, sound = sound }
end

return TitleMenu
