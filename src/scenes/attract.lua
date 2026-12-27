-- Attract mode: a Match without Sound effects between two Adaptive CPU opponents, over which 1, 2 and 3 start their kind of
-- play and anything else goes back to the title. The title goes there when it's left alone.

local Colours = require("src.colours")
local Controls = require("src.controls")
local Effects = require("sounds.effects")
local Feedback = require("src.feedback")
local Play = require("src.scenes.play")
local PLAYER_NAMES = require("src.player_names")
local Prompt = require("src.prompt")
local TitleMenu = require("src.title_menu")
local View = require("src.view")

local Attract = {}

local SETUP = { kind = "attract", sides = { "cpu", "cpu" } }
local RESULT_TIME = 2 -- seconds
local PROMPT_Z, PROMPT_PAD, PROMPT_H = 6, 6, 20 -- in Court units, then pixels

function Attract.enter(state)
  state.setup = SETUP
  Play.enter(state)
  state.attract = { result_left = RESULT_TIME }
end

-- The Match just finished, or its result has been showing. Returns the title once it has shown for long enough.
local function show_result(state, dt)
  local attract, points = state.attract, state.result.points
  if not attract.shown then
    attract.shown = true
    local text = ("%s WINS  %d - %d"):format(PLAYER_NAMES[state.result.winner], points[1], points[2])
    Feedback.notice(state.feedback, text, 0, RESULT_TIME)
  end
  attract.result_left = attract.result_left - dt
  return attract.result_left <= 0 and "title" or nil
end

function Attract.update(state, dt)
  local setup = TitleMenu.setup_of(Controls.menu(state.devices).choice)
  if setup then
    Effects.play("menu_confirm")
    state.setup = setup
    return "play"
  end
  if state.activity.touched then return "title" end
  Play.update(state, dt)
  if state.result then return show_result(state, dt) end
end

function Attract.draw(state)
  Play.draw(state)
  local devices = state.devices
  local prompt = {
    Controls.prompt_or_key(devices, "one_player"), Controls.prompt_or_key(devices, "two_players"), Controls.prompt_or_key(devices, "playground"),
    "to play  ", "any other key for the title",
  }
  local width = Prompt.width(prompt)
  local x, y = View.to_screen(0, PROMPT_Z)
  local left = util.round(x - width / 2)
  gfx.rect_fill(left - PROMPT_PAD, y - PROMPT_H / 2, width + PROMPT_PAD * 2, PROMPT_H, Colours.BLACK, 0.5)
  Prompt.draw(prompt, left, y - PROMPT_H / 2 + 2, Colours.WHITE)
end

return Attract
