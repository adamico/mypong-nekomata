-- "Clear Save Data" in Nekomata's pause menu deletes the saved file, and tells the game nothing. So this looks for
-- the file as a pause begins and as it ends: if it went, what the game holds goes too, or the next thing saved would
-- bring it all back. A file that was never there, as in a browser that keeps none, wasn't cleared.

local AchievementBook = require("src.achievement_book")
local AchievementPopup = require("src.achievement_popup")
local CpuSides = require("src.cpu_sides")
local Online = require("src.online")
local Saved = require("src.saved")

local SaveClearing = {}

-- Once a frame drawn, after `Activity.drawn`.
function SaveClearing.drawn(state)
  if state.activity.paused and state.saved_at_pause == nil then state.saved_at_pause = Saved.exists() end
end

-- Once a frame, before the scenes. The CPU opponents of a Session start afresh too, at the CPU level of a first
-- visit: one that learns would save what it had learnt after the Rally. So do the rules of Achievements, which can't tell
-- any more what this Match was without.
function SaveClearing.update(state)
  local was_there = state.saved_at_pause
  state.saved_at_pause = nil
  if not was_there or Saved.exists() then return end
  state.saved = Saved.load()
  Online.start_afresh(state)
  AchievementBook.start(state)
  AchievementPopup.start(state)
  if state.session then state.cpu_sides = CpuSides.from_saved(state.session, state.saved) end
end

return SaveClearing
