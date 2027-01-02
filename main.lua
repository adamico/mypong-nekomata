-- mypong: Pong with Twists, Smashes and Blocks. The rules are in src/session.lua and what it
-- requires, and the scenes that play and show them in src/scenes/.

local AchievementBook = require("src.achievement_book")
local AchievementPopup = require("src.achievement_popup")
local Activity = require("src.activity")
local Controls = require("src.controls")
local Devices = require("src.devices")
local Mouse = require("src.mouse")
local Music = require("src.music")
local Online = require("src.online")
local PauseMenu = require("src.pause_menu")
local Saved = require("src.saved")
local SaveClearing = require("src.save_clearing")
local Scenes = require("src.scenes")
local Version = require("src.version")
local View = require("src.view")

function _config()
  ---@type Nekomata.Config
  return {
    name = "mypong",
    game_id = "com.kc00l.mypong", -- never change it: saved data goes by it
    network = true, -- for the online leaderboard
    -- What only making the game needs stays out of its builds. In sounds/, that's the soundboard's own files (ADR-0021).
    export_exclude = {
      "tests", "tests.lua", "play_through.lua", "simulate.lua",
      "sounds/main.lua", "sounds/board.lua", "sounds/board_view.lua", "sounds/made_up_rally.lua",
    },
    game_width = View.WIDTH,
    game_height = View.HEIGHT,
    -- As fast as the display goes, up to this. Nekomata's own 60 judders on a display whose rate isn't a multiple of it, such
    -- as 144 Hz: a frame then stays for two refreshes, or three. The rules step 120 times a second whatever it is (src/clock.lua).
    max_fps = 240,
    -- Android installs a build over the last one only when the code has gone up.
    android_version_code = 4,
    android_version_name = Version,
  }
end

-- As the game starts, or after a live reload of one that began before it had Achievements.
local function start_achievements()
  if AchievementBook.start(State) then Saved.store(State.saved) end
  AchievementPopup.start(State)
end

function _init()
  State = {
    time = 0, saved = Saved.load(), devices = Devices.new(), activity = Activity.new(),
  }
  State.online = Online.new(State.saved)
  start_achievements()
  Scenes:change(State, "title")
end

function _update(dt)
  if not State.achievements then start_achievements() end
  State.time = State.time + dt
  Controls.update(State)
  SaveClearing.update(State)
  Scenes:update(State, dt)
  if Online.update(State, dt) then Saved.store(State.saved) end
  Mouse.keep_inside(State.mouse)
  Music.update(State)
  PauseMenu.update(State)
end

function _draw()
  Scenes:draw(State)
  Mouse.show_cursor(State.mouse)
  Activity.drawn(State.activity)
  SaveClearing.drawn(State)
end
