-- What becomes of the Adaptive CPU level's progress during a Session: it's told to the player, and what the
-- CPU opponent has learnt is saved after every Rally, so an abandoned Match counts too. In Attract mode it's
-- not told, and nothing's saved.

local Feedback = require("src.feedback")
local Saved = require("src.saved")

local CpuProgress = {}

local NEWS_DELAY = 0.45 -- once the Points have been seen, in seconds

local function ended_rally(events)
  for _, event in ipairs(events) do
    if event.type == "miss" or event.type == "ace" then return true end
  end
  return false
end

-- Passes one step's events on to the CPU opponents, and tells and saves what they change.
function CpuProgress.react(state, events)
  local changes = state.cpu_sides:react(events)
  for _, change in ipairs(state.session.kind ~= "attract" and changes or {}) do
    local text = ("CPU %s: %s"):format(change.steps_up and "STEPS UP" or "EASES OFF", change.level)
    Feedback.notice(state.feedback, text, NEWS_DELAY)
  end
  local learnt = ended_rally(events) and state.cpu_sides:learnt()
  if learnt then
    state.saved.adaptive = learnt
    Saved.store(state.saved)
  end
end

return CpuProgress
