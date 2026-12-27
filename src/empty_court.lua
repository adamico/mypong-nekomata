-- The Court behind the title and the help: a Backdrop pattern going by, and no pieces in play.

local Backdrop = require("src.backdrop")
local Session = require("src.session")
local View = require("src.view")

local EmptyCourt = {}

-- Picks another pattern, unless the title and the help are handing it to each other.
function EmptyCourt.enter(state, from)
  if from == "title" or from == "help" then return end
  state.backdrop = Backdrop.new()
  state.title_pattern = math.random(Session.BACKDROP_PATTERNS)
end

function EmptyCourt.update(state, dt)
  -- As in a Rally at a Serve's speed.
  Backdrop.update(state.backdrop, { phase = "rally", rally = { steps = 0 }, backdrop_pattern = state.title_pattern }, dt)
end

function EmptyCourt.draw(state)
  Backdrop.draw(state.backdrop, state.time)
  View.draw_walls()
end

return EmptyCourt
