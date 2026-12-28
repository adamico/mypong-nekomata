-- The title screen: the logo, the rules in brief and the menu, whose rows are in src/title_rows.lua.

local Colours = require("src.colours")
local Controls = require("src.controls")
local Effects = require("sounds.effects")
local EmptyCourt = require("src.empty_court")
local Logo = require("src.logo")
local Match = require("src.match")
local Prompt = require("src.prompt")
local Saved = require("src.saved")
local Text = require("src.text")
local TitleMenu = require("src.title_menu")
local Version = require("src.version")
local View = require("src.view")

local Title = {}

local X = View.WIDTH / 2
local LOGO_Y = 61
local RULES_Y, CONTROLS_Y = 96, 110 -- both the top of a line
local MENU_W, ROW_H = 236, 13
local MENU_LEFT, MENU_Y = X - MENU_W / 2, 177 -- its left edge and its middle
local WORDS_X = MENU_LEFT + 34
local PROMPT_Y = 233
local VERSION_X, VERSION_Y = View.WIDTH - 6, View.HEIGHT - 14 -- its right edge and its top
local CURSOR_SPEED = 22
local ATTRACT_WAIT = 10 -- how long it's left alone before Attract mode, in seconds

local VERSION_WORDS = "v" .. Version
local RULES = ("Make long Rallies: the most Points after %d Serves wins."):format(Match.SERVES)

function Title.enter(state, from)
  EmptyCourt.enter(state, from)
  state.menu = state.menu or TitleMenu.new()
  state.title = { age = 0, cursor = state.menu.at, alone = 0 }
end

function Title.update(state, dt)
  local title, menu = state.title, state.menu
  title.age = title.age + dt
  EmptyCourt.update(state, dt)
  local outcome = TitleMenu.step(menu, Controls.menu(state.devices), state.saved)
  title.cursor = util.lerp(menu.at, title.cursor, math.exp(-CURSOR_SPEED * dt))
  if outcome.sound then Effects.play(outcome.sound) end
  if outcome.changed then Saved.store(state.saved) end
  if outcome.setup then state.setup = outcome.setup end
  title.alone = state.activity.touched and 0 or title.alone + dt
  return outcome.scene or title.alone >= ATTRACT_WAIT and "attract" or nil
end

local function draw_row(row, y, is_at, state)
  Prompt.draw({ Controls.prompt(state.devices, row.choice) }, MENU_LEFT + 14, y)
  gfx.text(row.words, WORDS_X, y, is_at and Colours.YELLOW or Colours.WHITE)
  local value = row.value and row.value(state.saved)
  if not value then return end
  local right = MENU_LEFT + MENU_W - 16
  if row.change and is_at then
    local arrow = Controls.prompt(state.devices, "menu_change")
    local keys = { { arrow[1] }, value, { arrow[2] } }
    Prompt.draw(keys, right - Prompt.width(keys), y, Colours.YELLOW)
  else
    gfx.text(value, right - neko.measure_text(value), y, row.change and Colours.WHITE or Colours.GREY)
  end
end

-- Two small Paddles, either side of the row the menu is at.
local function draw_cursor(y)
  gfx.rect_fill(MENU_LEFT, y - 1, MENU_W, ROW_H, Colours.WHITE, 0.08)
  for player, x in ipairs({ MENU_LEFT + 3, MENU_LEFT + MENU_W - 4 }) do
    gfx.line_ex(x, y + 2, x, y + 10, 4, View.PADDLE_COLOURS[player])
    gfx.circ_fill(x, y + 2, 2, View.PADDLE_COLOURS[player])
    gfx.circ_fill(x, y + 10, 2, View.PADDLE_COLOURS[player])
  end
end

local function draw_menu(state)
  local rows = TitleMenu.ROWS
  local height = #rows * ROW_H
  local top = util.round(MENU_Y - height / 2)
  gfx.rect_fill(MENU_LEFT - 4, top - 5, MENU_W + 8, height + 8, Colours.BLACK, 0.75)
  gfx.rect(MENU_LEFT - 4, top - 5, MENU_W + 8, height + 8, Colours.WALL_DARK)
  draw_cursor(util.round(top + (state.title.cursor - 1) * ROW_H))
  for i, row in ipairs(rows) do draw_row(row, top + (i - 1) * ROW_H, i == state.menu.at, state) end
end

local function draw_prompt(y, items)
  Prompt.draw(items, X - Prompt.width(items) / 2, y, Colours.WALL)
end

function Title.draw(state)
  local devices = state.devices
  EmptyCourt.draw(state)
  Logo.draw(X, LOGO_Y, state.title.age, state.time)
  Text.centred(RULES, X, RULES_Y + 6, Colours.WHITE)
  draw_prompt(CONTROLS_Y, {
    Controls.prompt(devices, "move"), "move  ", Controls.prompt(devices, "fire"), "hold and move to Twist, let go to Smash",
  })
  draw_menu(state)
  draw_prompt(PROMPT_Y, { Controls.prompt(devices, "menu_move"), "move  ", Controls.prompt(devices, "confirm"), "choose" })
  gfx.text(VERSION_WORDS, VERSION_X - neko.measure_text(VERSION_WORDS), VERSION_Y, Colours.GREY)
end

return Title
