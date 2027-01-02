-- The end screen: who won the Match and both players' Points, over the Court as it was left. Fire
-- plays another one like it, 1, 2 and 3 start their kind of play, L goes to the online leaderboard, and X back
-- to the title screen.

local AchievementPopup = require("src.achievement_popup")
local Backdrop = require("src.backdrop")
local Colours = require("src.colours")
local Controls = require("src.controls")
local Effects = require("sounds.effects")
local Feedback = require("src.feedback")
local OnlineWords = require("src.online_words")
local Play = require("src.scenes.play")
local PLAYER_NAMES = require("src.player_names")
local Prompt = require("src.prompt")
local Text = require("src.text")
local TitleMenu = require("src.title_menu")
local View = require("src.view")

local MatchEnd = {}

local PAUSE = 0.6 -- so a Fire meant for the Match doesn't skip the result
local WIDTH, HEIGHT = 292, 160

function MatchEnd.enter(state)
  state.shown = 0
  AchievementPopup.enter(state)
end

-- Plays the Sound effect of leaving for `scene`, and returns it.
local function go(scene)
  Effects.play(scene == "title" and "menu_back" or "menu_confirm")
  return scene
end

function MatchEnd.update(state, dt)
  state.shown = state.shown + dt
  Feedback.update(state.feedback, dt) -- a notice of the last Rally has yet to fade
  Backdrop.update(state.backdrop, state.session, dt)
  AchievementPopup.update(state, dt, math.huge)
  local choice = Controls.menu(state.devices).choice
  local setup = TitleMenu.setup_of(choice)
  if setup then
    state.setup = setup
    return go("play")
  end
  if choice == "title" or choice == "leaderboard" then return go(choice) end
  if state.shown >= PAUSE and Controls.fire_pressed(state.devices, state.session.sides, state.mouse) then return go("play") end
end

-- A lone player reads the result as their own.
local function winner_text(sides, result)
  if not result.highscore then return PLAYER_NAMES[result.winner] .. " WINS" end
  return sides[result.winner] == "player" and "YOU WIN" or "CPU WINS"
end

local function draw_prompt(items, x, y)
  Prompt.draw(items, x - Prompt.width(items) / 2, y)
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
  local devices, online_words = state.devices, OnlineWords.after_match(state)
  if online_words then draw_prompt(online_words, x, top + 92) end
  draw_prompt({
    Controls.prompt(devices, "fire"), "play again  ", Controls.prompt(devices, "title"), "back to title",
  }, x, top + HEIGHT - 42)
  draw_prompt({
    Controls.prompt_or_key(devices, "one_player"), "one player  ", Controls.prompt_or_key(devices, "two_players"), "two players  ",
    Controls.prompt_or_key(devices, "playground"), "Playground",
  }, x, top + HEIGHT - 22)
  AchievementPopup.draw_at_top(state)
end

return MatchEnd
