-- mypong: Pong with Twists, Smashes and Blocks. The rules are in src/session.lua and what it
-- requires, and the scenes that play and show them in src/scenes/.

local Music = require("src.music")
local Scenes = require("src.scenes")
local View = require("src.view")

function _config()
  ---@type Nekomata.Config
  return { name = "mypong", game_id = "com.kc00l.mypong", game_width = View.WIDTH, game_height = View.HEIGHT }
end

function _init()
  State = { time = 0, setup = { kind = "match", sides = { "player", "player" } } }
  Scenes:change(State, "play")
end

function _update(dt)
  State.time = State.time + dt
  Scenes:update(State, dt)
  Music.update(State)
end

function _draw()
  Scenes:draw(State)
end
