-- The game's own item in Nekomata's pause menu: where it's offered and what it does.

local AchievementBook = require("src.achievement_book")
local Activity = require("src.activity")
local Devices = require("src.devices")
local Online = require("src.online")
local Saved = require("src.saved")
local T = require("tests.support")

local tests = {}

-- Runs `play(pause_menu, items)` with a fresh PauseMenu on a stand-in for Nekomata's menu, whose
-- items are by label.
local function with_menu(play)
  local items, real, loaded = {}, neko, package.loaded["src.pause_menu"]
  neko = setmetatable({
    menu_item = function(label, callback) items[label] = callback end,
    clear_menu_items = function()
      for label in pairs(items) do items[label] = nil end
    end,
    save = function() error("nothing is to be saved") end,
  }, { __index = real })
  package.loaded["src.pause_menu"] = nil
  local ok, message = pcall(function() play(require("src.pause_menu"), items) end)
  neko, package.loaded["src.pause_menu"] = real, loaded
  if not ok then error(message, 0) end
end

tests["Back to title is offered in a Session and on its end screen, and nowhere else"] = function()
  with_menu(function(PauseMenu, items)
    for _, case in ipairs({
      { "title", false }, { "play", true }, { "match_end", true }, { "play", true }, { "title", false }, { "attract", true }, { "title", false }, { "help", false },
    }) do
      PauseMenu.update({ scene = case[1] })
      T.equal(items["Back to title"] ~= nil, case[2], "offered in " .. case[1])
    end
  end)
end

tests["going back to the title abandons the Match and leaves the Highscore alone"] = function()
  with_menu(function(PauseMenu, items)
    local real_state = State
    State = {
      time = 0, saved = Saved.from({ rules = Online.SETTINGS.rules, highscore = 40 }), activity = Activity.new(), devices = Devices.new(),
      setup = { kind = "match", sides = { "player", "cpu" } },
    }
    AchievementBook.start(State)
    local ok, message = pcall(function()
      local Scenes = require("src.scenes")
      Scenes:change(State, "play")
      State.session.match.earned = { 500, 0 }
      PauseMenu.update(State)
      items["Back to title"]()
      T.equal(State.scene, "title")
      Scenes:update(State, 1 / 60)
      T.equal(State.scene, "title")
      T.equal(State.saved.highscore, 40)
      PauseMenu.update(State)
      T.equal(next(items), nil, "nothing is offered on the title")
    end)
    State = real_state
    if not ok then error(message, 0) end
  end)
end

return tests
