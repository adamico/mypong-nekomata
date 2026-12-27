-- The end screen: who won the Match and both players' Points, over the Court as it was left. Fire
-- plays another one like it, and X goes back to the title screen.

local Backdrop = require("src.backdrop")
local Colours = require("src.colours")
local Controls = require("src.controls")
local Feedback = require("src.feedback")
local Play = require("src.scenes.play")
local Prompt = require("src.prompt")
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
  Feedback.update(state.feedback, dt) -- a notice of the last Rally has yet to fade
  Backdrop.update(state.backdrop, state.session, dt)
  if state.shown >= PAUSE and Controls.fire_pressed(state.session.sides, state.mouse) then return "play" end
  if Controls.menu().choice == "title" then return "title" end
end

-- A lone player reads the result as their own.
local function winner_text(sides, result)
  if not result.highscore then return WINNERS[result.winner] end
  return sides[result.winner] == "player" and "YOU WIN" or "CPU WINS"
end

function MatchEnd.draw(state)
  Play.draw(state)
  local result, sides = state.result, state.session.sides
  local x, y = View.WIDTH / 2, View.HEIGHT / 2
  local left, top = x - WIDTH / 2, y - HEIGHT / 2
  gfx.rect_fill(left, top, WIDTH, HEIGHT, Colours.BLACK, 0.9)
  gfx.rect(left, top, WIDTH, HEIGHT, View.PADDLE_COLOURS[result.winner])
  Text.centred(winner_text(sides, result), x, top + 28, View.PADDLE_COLOURS[result.winner], 3)
  if state.new_highscore then Text.centred("New Highscore!", x, top + 52, Colours.YELLOW) end
  Text.centred("POINTS", x, top + 78, Colours.GREY)
  for player, points in ipairs(result.points) do
    local side = state.session.paddles[player].side
    Text.centred(points, x + side * 70, top + 76, View.PADDLE_COLOURS[player], 2)
  end
  local prompt = { Controls.prompt("fire"), "play again  ", Controls.prompt("title"), "back to title" }
  Prompt.draw(prompt, x - Prompt.width(prompt) / 2, top + HEIGHT - 26)
end

return MatchEnd
