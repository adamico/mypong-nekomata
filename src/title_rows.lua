-- The title's menu, a row for each thing it offers, in order. Add a row here, and its key to
-- CHOICES and PROMPTS in src/controls.lua: it's then reached by moving to it and by its key.

local AchievementBook = require("src.achievement_book")
local CpuLabel = require("src.cpu_label")
local Saved = require("src.saved")

---@class TitleRow
---@field choice string the choice of src/controls.lua that goes straight to it
---@field words string
---@field value? fun(saved: Saved): string? what shows at its right
---@field setup? table  the `State.setup` of the kind of play it starts
---@field scene? string or the scene it goes to
---@field change? fun(saved: Saved, by: integer) or the setting it changes, one on (1) or back (-1)

---@type TitleRow[]
return {
  {
    choice = "one_player", words = "One player", setup = { kind = "match", sides = { "player", "cpu" } },
    value = function(saved) return saved.highscore > 0 and "Highscore " .. saved.highscore or nil end,
  },

  { choice = "two_players", words = "Two players", setup = { kind = "match", sides = { "player", "player" } } },

  { choice = "playground", words = "Playground", setup = { kind = "playground", sides = { "player", "cpu" } } },

  {
    choice = "cpu_level", words = "CPU level",
    value = function(saved) return CpuLabel.name(saved.cpu_level) end,
    change = Saved.change_cpu_level,
  },

  {
    choice = "leaderboard", words = "Online top 10", scene = "leaderboard",
    value = function(saved)
      local player = saved.leaderboard.player
      return player.posting and "Posting as " .. player.letters or nil
    end,
  },

  {
    choice = "achievements", words = "Achievements", scene = "achievements",
    value = AchievementBook.progress,
  },

  { choice = "help", words = "Help", scene = "help" },

  {
    choice = "mouse", words = "Mouse",
    value = function(saved) return saved.mouse_player > 0 and "Player " .. saved.mouse_player or "No one" end,
    change = function(saved, by) saved.mouse_player = (saved.mouse_player + by) % 3 end,
  },
}
