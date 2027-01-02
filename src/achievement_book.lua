-- The Achievements the player has, on Nekomata's library: `State.achievements` is the library's book, and
-- `State.saved.achievements` what's kept of it between visits. src/achievement_rules.lua says what was earned.
--
-- libraries/achievements.lua is a copy of the file in Nekomata's repository: change it there, never here.
-- https://github.com/nekomata-engine/nekomata/tree/main/site/community/libraries/achievements

local Library = require("libraries.achievements")
local LIST = require("src.achievement_list")
local Saved = require("src.saved")

local AchievementBook = {}

Library.setup({ list = LIST }) -- out here, not in `_init`: a live reload forgets it, and runs this again

local function update_saved(state)
  state.saved.achievements = Library.to_save(state.achievements)
end

-- Starts from `state.saved`, as the game starts or the saved data was cleared. What's damaged there is dropped.
function AchievementBook.start(state)
  state.achievements = Library.new(state.saved.achievements)
  update_saved(state)
end

-- Takes in one step's events of the Session under way, and saves at once what they unlock.
function AchievementBook.react(state, events)
  local is_new = false
  for _, id in ipairs(state.achievement_rules:react(events, state.cpu_sides)) do
    is_new = Library.unlock(state.achievements, id) or is_new
  end
  if not is_new then return end
  update_saved(state)
  Saved.store(state.saved)
end

-- How many of the game's Achievements are unlocked.
---@param saved Saved
function AchievementBook.count(saved)
  local count = 0
  for _, achievement in ipairs(LIST) do
    if saved.achievements.unlocked[achievement.id] then count = count + 1 end
  end
  return count
end

-- The same out of how many there are, as the player reads it.
---@param saved Saved
function AchievementBook.progress(saved)
  return AchievementBook.count(saved) .. " / " .. #LIST
end

return AchievementBook
