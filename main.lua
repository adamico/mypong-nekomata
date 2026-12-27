-- mypong: Pong with Twists, Smashes and Blocks. The rules are in src/session.lua and what it
-- requires, and the scenes that play and show them in src/scenes/.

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
local View = require("src.view")

function _config()
  ---@type Nekomata.Config
  return {
    name = "mypong",
    game_id = "com.kc00l.mypong", -- never change it: saved data goes by it
    network = true, -- for the online leaderboard
    game_width = View.WIDTH,
    game_height = View.HEIGHT,
    -- Android installs a build over the last one only when the code has gone up.
    android_version_code = 2,
    android_version_name = "1.1.0",
  }
end

-- A Session never starts a connection.
local OFFLINE_IN = { play = true, attract = true } -- by scene

function _init()
  State = {
    time = 0, saved = Saved.load(), devices = Devices.new(), activity = Activity.new(), online = Online.new(),
  }
  Scenes:change(State, "title")
end

function _update(dt)
  State.time = State.time + dt
  Controls.update(State)
  SaveClearing.update(State)
  Scenes:update(State, dt)
  Online.update(State.online, State.saved, dt, not OFFLINE_IN[State.scene])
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
