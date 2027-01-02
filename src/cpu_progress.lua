-- What becomes of the Adaptive CPU level's progress during a Session: it's told to the player, and what the
-- CPU opponent has learnt is to be saved after every Rally, so an abandoned Match counts too. In Attract mode it's
-- not told, and nothing's to be saved.

local Feedback = require("src.feedback")
local Session = require("src.session")

local CpuProgress = {}

local NEWS_DELAY = 0.45 -- once the Points have been seen, in seconds

-- Passes one step's events on to the CPU opponents, and tells what they change. Returns whether `state.saved`
-- changed, which is still to be stored.
---@return boolean
function CpuProgress.react(state, events)
  local changes = state.cpu_sides:react(events)
  for _, change in ipairs(state.session.kind ~= "attract" and changes or {}) do
    local text = ("CPU %s: %s"):format(change.steps_up and "STEPS UP" or "EASES OFF", change.level)
    Feedback.notice(state.feedback, text, NEWS_DELAY)
  end
  local learnt = Session.ended_rally(events) and state.cpu_sides:learnt()
  if not learnt then return false end
  state.saved.adaptive = learnt
  return true
end

return CpuProgress
