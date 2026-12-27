-- The help: a page at a time of src/help_pages.lua, with every control and the rules.

local Colours = require("src.colours")
local Controls = require("src.controls")
local Effects = require("sounds.effects")
local EmptyCourt = require("src.empty_court")
local Prompt = require("src.prompt")
local Text = require("src.text")
local View = require("src.view")

local PAGES = require("src.help_pages")

local Help = {}

local X = View.WIDTH / 2
local PANEL = { x = 60, y = 25, w = 360, h = 220 }
local TITLE_Y = 40
local TOP, LINE_H, HEADING_GAP = 58, 15, 5
local LEFT, WORDS_X = PANEL.x + 14, PANEL.x + 130
local PROMPT_Y = PANEL.y + PANEL.h - 19

function Help.enter(state, from)
  EmptyCourt.enter(state, from)
  state.help_page = 1
end

function Help.update(state, dt)
  EmptyCourt.update(state, dt)
  local asked = Controls.menu(state.devices)
  state.help_page = (state.help_page - 1 + asked.change) % #PAGES + 1
  if asked.confirm or asked.choice == "title" or asked.choice == "help" then
    Effects.play("menu_back")
    return "title"
  end
  if asked.change ~= 0 then Effects.play("menu_move") end
end

-- A line is a heading, a picture, words alone, or keys and what they do.
local function draw_line(line, y, state)
  if line.heading then
    gfx.text(line.heading, LEFT, y + HEADING_GAP, line.colour or Colours.YELLOW)
    return y + LINE_H + HEADING_GAP
  elseif line.picture then
    line.picture(y, state.time, state.devices)
    return y + line.height
  end
  if line.keys then
    Prompt.draw(type(line.keys) == "function" and line.keys(state.devices) or line.keys, LEFT + 6, y)
  end
  gfx.text(line.words, line.keys and WORDS_X or LEFT + 6, y, Colours.WHITE)
  return y + LINE_H
end

-- A dot for each page, the one showing lit.
local function draw_dots(at)
  for i = 1, #PAGES do
    gfx.circ_fill(X + (i - (#PAGES + 1) / 2) * 10, TITLE_Y + 12, 2, i == at and Colours.YELLOW or Colours.WALL_DARK)
  end
end

function Help.draw(state)
  EmptyCourt.draw(state)
  gfx.rect_fill(PANEL.x, PANEL.y, PANEL.w, PANEL.h, Colours.BLACK, 0.88)
  gfx.rect(PANEL.x, PANEL.y, PANEL.w, PANEL.h, Colours.WALL_DARK)
  local page = PAGES[state.help_page] or PAGES[1] -- a live reload can take pages away
  Text.centred(page.title, X, TITLE_Y - 4, Colours.CYAN, 2)
  draw_dots(state.help_page)
  local y = TOP
  for _, line in ipairs(page) do y = draw_line(line, y, state) end
  local devices = state.devices
  local prompt = { Controls.prompt(devices, "menu_change"), "turn the page  ", Controls.prompt(devices, "confirm"), "back to title" }
  Prompt.draw(prompt, X - Prompt.width(prompt) / 2, PROMPT_Y, Colours.WALL)
end

return Help
