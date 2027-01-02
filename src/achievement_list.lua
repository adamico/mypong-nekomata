-- The Achievements, in the order their screen lists them: down its left column, then its right, six in each. Each is a
-- file in src/achievements/, which returns:
--
--   id    its name in code and in players' saves: for good, so never change it or use it again for another
--   name  what the player reads, up to 20 letters
--   how   how to get it: two lines on the screen, so up to about 60 letters. Any number in it comes from the rule
--   on    what earns it: for each type of event it looks at, `function(event, play)`, which returns true when the event
--         earns it. The events are the Session's (src/session.lua), and `play` is in src/achievement_rules.lua
--   goal  for one that counts: how often to earn it before it's the player's
--
-- Its icon goes in src/achievement_icons.lua.

---@class Achievement
---@field id string
---@field name string
---@field how string
---@field on table<string, fun(event: table, play: AchievementRules.Play): boolean?>
---@field goal? integer

---@type Achievement[]
return {
  require("src.achievements.game_and_match"),

  -- How a Rally is won.
  require("src.achievements.hold_that_thought"),
  require("src.achievements.off_the_rim"),
  require("src.achievements.extinguisher"),
  require("src.achievements.three_strikes"),

  -- A long Rally, and its Pick-ups.
  require("src.achievements.full_hands"),
  require("src.achievements.marathon"),

  -- A whole Match.
  require("src.achievements.spotless"),
  require("src.achievements.cold_hands"),
  require("src.achievements.four_figures"),
  require("src.achievements.dethroned"),

  -- Over all Matches.
  require("src.achievements.regular"),
}
