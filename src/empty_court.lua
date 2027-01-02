-- The Court behind the title, the help, the leaderboard and the Achievements: a Backdrop pattern going by, and no pieces in play.

local Backdrop = require("src.backdrop")
local Session = require("src.session")
local View = require("src.view")

local EmptyCourt = {}

local SHOWN_IN = { title = true, help = true, leaderboard = true, achievements = true } -- by scene

-- Picks another pattern, unless those scenes are handing it to each other.
function EmptyCourt.enter(state, from)
  if SHOWN_IN[from] then return end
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
