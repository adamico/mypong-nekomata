-- The soundboard's screen: its buttons, which the mouse and the drawing share, and the drawing.

local Effects = require("effects")
local Picks = require("picks")

local BoardView = {}

BoardView.WIDTH, BoardView.HEIGHT = 480, 270

local ROW_Y, ROW_H, VERSION_H, TEXT_H = 20, 10.7, 10, 12
local TITLE_X, VERSION_X, VERSION_W = 8, 108, 60
local PANEL_X, PANEL_W, BUTTON_H = 304, 168, 14
local PLACES = { { "Left 1", -1 }, { "Centre 2", 0 }, { "Right 3", 1 } }
local BY_TITLES = { speed_steps = "At Speed steps", wind_up = "At wind-up", arrival = "As each arrives" }
local ARRIVALS = { "Serves", "Paddles", "Ball" }
local HELP = { "Click, or use the arrows", "to choose. S: next step" }

---@class BoardView.Button
---@field x number
---@field y number
---@field w number
---@field h number
---@field label string
---@field on boolean  drawn lit
---@field press fun(board: Board)

local function button(x, y, w, h, label, on, press)
  return { x = x, y = y, w = w, h = h, label = label, on = on, press = press }
end

-- `count` buttons filling the panel's width at `y`; `make` returns each one's label, `on` and `press`.
local function add_row(buttons, y, count, make)
  local w = PANEL_W / count
  for i = 1, count do table.insert(buttons, button(PANEL_X + (i - 1) * w, y, w - 2, BUTTON_H, make(i))) end
end

-- Every button there is now.
---@return BoardView.Button[]
function BoardView.buttons(board)
  local buttons = {}
  for row, effect in ipairs(Effects.LIST) do
    for i, version in ipairs(effect.versions) do
      local label = version .. (Picks[effect.key] == version and " *" or "")
      table.insert(buttons, button(VERSION_X + (i - 1) * (VERSION_W + 2), util.round(ROW_Y + (row - 1) * ROW_H), VERSION_W, VERSION_H,
        label, board.chosen[effect.key] == version, function(b) b:choose(row, version) end))
    end
  end
  add_row(buttons, 74, 3, function(i)
    local label, pan = PLACES[i][1], PLACES[i][2]
    return label, board.pan == pan, function(b) b:set_pan(pan) end
  end)
  local effect = board:effect()
  if effect.by then
    add_row(buttons, 114, #effect.values, function(i)
      local label = effect.by == "arrival" and ARRIVALS[i] or tostring(effect.values[i])
      return label, board.step[effect.key] == i, function(b) b:set_step(i) end
    end)
    add_row(buttons, 132, 1, function() return "Every step in turn  T", false, function(b) b:play_steps() end end)
  end
  add_row(buttons, 40, 1, function() return "Play  Space", false, function(b) b:play() end end)
  add_row(buttons, 180, 1, function()
    return board.rally and "Stop the Rally  R" or "Play a made-up Rally  R", board.rally, function(b) b:toggle_rally() end
  end)
  return buttons
end

-- The button under the mouse, or nil.
---@return BoardView.Button?
function BoardView.hovered(board)
  for _, b in ipairs(BoardView.buttons(board)) do
    if input.mouse_over(b.x, b.y, b.w, b.h) then return b end
  end
end

local function draw_button(b)
  local over = input.mouse_over(b.x, b.y, b.w, b.h)
  gfx.rect_fill(b.x, b.y, b.w, b.h, b.on and gfx.COLOR_ORANGE or gfx.COLOR_DARK_BLUE)
  if over then gfx.rect(b.x, b.y, b.w, b.h, gfx.COLOR_WHITE) end
  local w = neko.measure_text(b.label)
  gfx.text(b.label, util.round(b.x + (b.w - w) / 2), b.y + (b.h - TEXT_H) / 2, b.on and gfx.COLOR_BLACK or gfx.COLOR_LIGHT_GRAY)
end

function BoardView.draw(board)
  gfx.clear(gfx.COLOR_BLACK)
  gfx.text("mypong Sound effects", TITLE_X, 5, gfx.COLOR_WHITE)
  gfx.text("* the game's pick now, in sounds/picks.lua", 212, 5, gfx.COLOR_INDIGO)
  local playing = board:playing()
  for row, effect in ipairs(Effects.LIST) do
    local y = util.round(ROW_Y + (row - 1) * ROW_H)
    local selected = row == board.row
    if selected then gfx.rect_fill(TITLE_X - 4, y, VERSION_X - TITLE_X + 2, VERSION_H, gfx.COLOR_DARK_GRAY) end
    local colour = effect.key == playing and gfx.COLOR_YELLOW or selected and gfx.COLOR_WHITE or gfx.COLOR_LIGHT_GRAY
    gfx.text(effect.title, TITLE_X, y + (VERSION_H - TEXT_H) / 2, colour)
  end
  local effect = board:effect()
  gfx.text(effect.title .. ": " .. board.chosen[effect.key], PANEL_X, 25, gfx.COLOR_WHITE)
  gfx.text("From", PANEL_X, 60, gfx.COLOR_INDIGO)
  if effect.by then gfx.text(BY_TITLES[effect.by], PANEL_X, 100, gfx.COLOR_INDIGO) end
  gfx.text("The chosen ones together", PANEL_X, 166, gfx.COLOR_INDIGO)
  for _, b in ipairs(BoardView.buttons(board)) do draw_button(b) end
  for i, line in ipairs(HELP) do gfx.text(line, PANEL_X, 226 + i * TEXT_H, gfx.COLOR_INDIGO) end
end

return BoardView
