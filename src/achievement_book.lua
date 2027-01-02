-- The Achievements the player has, on Nekomata's library: `State.achievements` is the library's book, and
-- `State.saved.achievements` what's kept of it between visits. src/achievement_rules.lua says what was earned.
--
-- libraries/achievements.lua is a copy of the file in Nekomata's repository: change it there, never here.
-- https://github.com/nekomata-engine/nekomata/tree/main/site/community/libraries/achievements

local Library = require("libraries.achievements")
local LIST = require("src.achievement_list")
local Session = require("src.session")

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

-- Counts once towards the Achievement with this id if it has a goal, else unlocks it. Returns whether that unlocked it.
local function earn(state, id)
  for _, achievement in ipairs(LIST) do
    if achievement.id == id then
      return (achievement.goal and Library.add or Library.unlock)(state.achievements, id)
    end
  end
end

-- Whether any count went up since `state.saved` last took them.
local function has_counted(state)
  for id, count in pairs(state.achievements.counts) do
    if state.saved.achievements.counts[id] ~= count then return true end
  end
  return false
end

-- Takes in one step's events of the Session under way. Returns whether `state.saved` changed, which is still to be
-- stored: at once with what they unlock, and after every Rally with what they count, so an abandoned Match counts too.
---@return boolean
function AchievementBook.react(state, events)
  local is_new = false
  for _, id in ipairs(state.achievement_rules:react(events, state.cpu_sides)) do
    is_new = earn(state, id) or is_new
  end
  if not is_new and not (Session.ended_rally(events) and has_counted(state)) then return false end
  update_saved(state)
  return true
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
