-- The end screen: who won the Match and both players' Points, over the Court as it was left. Fire
-- plays another one like it.

local Backdrop = require("src.backdrop")
local Colours = require("src.colours")
local Controls = require("src.controls")
local Play = require("src.scenes.play")
local Text = require("src.text")
local View = require("src.view")

local MatchEnd = {}

local PAUSE = 0.6 -- so a Fire meant for the Match doesn't skip the result
local WIDTH, HEIGHT = 280, 140
local WINNERS = { "CYAN WINS", "ORANGE WINS" }

function MatchEnd.enter(state)
  state.shown = 0
end

function MatchEnd.update(state, dt)
  state.shown = state.shown + dt
  Backdrop.update(state.backdrop, state.session, dt)
  if state.shown >= PAUSE and Controls.fire_pressed() then return "play" end
end

function MatchEnd.draw(state)
  Play.draw(state)
  local result = state.result
  local x, y = View.WIDTH / 2, View.HEIGHT / 2
  local left, top = x - WIDTH / 2, y - HEIGHT / 2
  gfx.rect_fill(left, top, WIDTH, HEIGHT, Colours.BLACK, 0.9)
  gfx.rect(left, top, WIDTH, HEIGHT, View.PADDLE_COLOURS[result.winner])
  Text.centred(WINNERS[result.winner], x, top + 28, View.PADDLE_COLOURS[result.winner], 3)
  Text.centred("POINTS", x, top + 78, Colours.GREY)
  for player, points in ipairs(result.points) do
    local side = state.session.paddles[player].side
    Text.centred(points, x + side * 70, top + 76, View.PADDLE_COLOURS[player], 2)
  end
  Text.centred(("Press %s to play again"):format(Controls.FIRE_NAME), x, top + HEIGHT - 20, Colours.WHITE)
end

return MatchEnd
