-- Says which Achievements are earned: it's handed the events of each of the Session's steps, and the Session knows
-- nothing of it. What earns each is in that one's file in src/achievements/. Only a one-player Match earns any. It
-- remembers no more than the Match under way, so it may say again what the player already has.

local LIST = require("src.achievement_list")
local LastReturns = require("src.last_returns")

---@class AchievementRules.Play what an Achievement's rule is given with an event
---@field session Session as it is after the step
---@field player integer  the one player, never the CPU opponent
---@field cpu_level integer the CPU opponent's as it plays now: a fixed one, or Adaptive.LEVEL
---@field rally table     what this Achievement alone keeps, for its rule to fill: empty again at each Serve
---@field match table     the same for the whole Match
---@field saw_whole_match boolean false if they began during the Match, for a rule that asks what didn't happen in it
---@field last_returns LastReturns of each Ball of the Rally, this event's included: the same for every Achievement

---@class AchievementRules
---@field private session Session
---@field private player? integer nil when nothing can be earned
---@field private saw_whole_match boolean
---@field private plays table<string, AchievementRules.Play> by the Achievement's id
---@field private last_returns LastReturns
local AchievementRules = {}
AchievementRules.__index = AchievementRules

-- They can begin during a Match too, when what they remembered of it was cleared. They then know nothing of what came before,
-- so `saw_whole_match` is false until the next one.
---@param session Session
function AchievementRules.new(session)
  return setmetatable({
    session = session, player = session:only_player(), plays = {}, last_returns = LastReturns.new(),
    saw_whole_match = session.phase == "opening",
  }, AchievementRules)
end

---@private
function AchievementRules:play_of(id)
  local play = self.plays[id] or {
    session = self.session, player = self.player, rally = {}, match = {}, last_returns = self.last_returns,
    saw_whole_match = self.saw_whole_match,
  }
  self.plays[id] = play
  return play
end

-- Takes in one step's events. The CPU level comes from `cpu_sides`, those of that step, as clearing the saved data during
-- a Match changes them. Returns the ids of the Achievements they earn, one that counts as often as it was earned.
---@param events table[]
---@param cpu_sides CpuSides
---@return string[]
function AchievementRules:react(events, cpu_sides)
  local earned = {}
  if not self.player then return earned end
  local cpu_level = cpu_sides:level_of(3 - self.player)
  for _, event in ipairs(events) do
    self.last_returns:react(event)
    for _, achievement in ipairs(LIST) do
      local play, rule = self:play_of(achievement.id), achievement.on[event.type]
      play.cpu_level = cpu_level
      if event.type == "served" then play.rally = {} end
      if rule and rule(event, play) then table.insert(earned, achievement.id) end
    end
  end
  return earned
end

return AchievementRules
