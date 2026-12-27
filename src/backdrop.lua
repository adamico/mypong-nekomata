-- What's behind the Net, the Points and the pieces in play: for now a plain floor on black. The
-- Backdrop pattern (`session.backdrop_pattern`) and the starfield go here (#14).

local Colours = require("src.colours")
local View = require("src.view")

local Backdrop = {}

function Backdrop.draw()
  gfx.clear(Colours.BLACK)
  local court = View.COURT
  gfx.rect_fill(court.x, court.y, court.w, court.h, Colours.FLOOR)
end

return Backdrop
