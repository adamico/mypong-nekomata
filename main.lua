-- mypong: Pong with Twists, Smashes and Blocks. The rules are in src/session.lua and what it
-- requires, the devices in src/controls.lua and the drawing in src/view.lua.

local Clock = require("src.clock")
local Controls = require("src.controls")
local Session = require("src.session")
local View = require("src.view")

function _config()
  ---@type Nekomata.Config
  return { name = "mypong", game_id = "com.kc00l.mypong", game_width = View.WIDTH, game_height = View.HEIGHT }
end

function _init()
  State = { session = Session.new({ random = math.random }), clock = Clock.new(), time = 0 }
end

function _update(dt)
  State.time = State.time + dt
  State.clock:advance(dt, Controls.read(), function(inputs, step) State.session:step(inputs, step) end)
end

function _draw()
  View.draw(State.session, State.clock:blend(), State.time)
end
