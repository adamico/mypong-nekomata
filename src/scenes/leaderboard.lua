-- The online leaderboard: the top 10 on the left, and on the right who the player is there, with a menu to
-- start posting, pick other letters or stop. It's reached from the title and from the end screen.

local Colours = require("src.colours")
local Controls = require("src.controls")
local Effects = require("sounds.effects")
local EmptyCourt = require("src.empty_court")
local Identity = require("src.identity")
local LetterPicker = require("src.letter_picker")
local Online = require("src.online")
local Prompt = require("src.prompt")
local Text = require("src.text")
local View = require("src.view")

local Leaderboard = {}

local PANEL = { x = 40, y = 25, w = 400, h = 220 }
local TITLE_Y = PANEL.y + 18
local TOP, LINE_H = 66, 14
local LIST_X, LETTERS_X, POINTS_RIGHT = PANEL.x + 20, PANEL.x + 46, PANEL.x + 150
local LIST_W = 146
local WORDS_X, WORDS_W = PANEL.x + 186, 196
local MENU_Y = 150
local PICKER_Y, LETTER_GAP = 170, 32
local PROMPT_Y = PANEL.y + PANEL.h - 19

function Leaderboard.enter(state, from)
  EmptyCourt.enter(state, from)
  state.leaderboard = { at = 1, back_to = from == "match_end" and from or "title" }
end

local function pick_letters(state)
  state.leaderboard.picker = LetterPicker.new(state.saved.identity.letters)
end

local JOIN = { words = "Post my Points", act = pick_letters }
local RENAME = { words = "Change my letters", act = pick_letters }
local LEAVE = { words = "Stop posting", act = function(state) Online.leave(state.online, state.saved) end }
local BACK = { words = "Back", act = function(state) return state.leaderboard.back_to end }

-- The menu's rows now. Each has what choosing it does, which may return the scene to go to.
local function rows_of(identity)
  return identity.posting and { RENAME, LEAVE, BACK } or { JOIN, BACK }
end

local function update_picker(state, asked)
  local screen, identity = state.leaderboard, state.saved.identity
  if asked.choice == "title" then
    screen.picker = nil
    Effects.play("menu_back")
    return
  end
  local picker = screen.picker
  local was_at, was_word = picker.at, LetterPicker.word(picker)
  local letters = LetterPicker.step(picker, asked)
  if letters and letters == identity.refused then return end
  if asked.confirm then
    Effects.play("menu_confirm")
  elseif picker.at ~= was_at or LetterPicker.word(picker) ~= was_word then
    Effects.play("menu_move")
  end
  if not letters then return end
  screen.picker, screen.at = nil, #rows_of({ posting = true })
  Online.sign(state.online, state.saved, letters)
end

function Leaderboard.update(state, dt)
  EmptyCourt.update(state, dt)
  Online.want_list(state.online)
  local screen, asked = state.leaderboard, Controls.menu(state.devices)
  if screen.picker then return update_picker(state, asked) end
  if asked.choice == "title" or asked.choice == "leaderboard" then
    Effects.play("menu_back")
    return screen.back_to
  end
  local rows = rows_of(state.saved.identity)
  screen.at = util.wrap(math.min(screen.at, #rows) + asked.move, 1, #rows + 1)
  if not asked.confirm then
    if asked.move ~= 0 then Effects.play("menu_move") end
    return nil
  end
  Effects.play(rows[screen.at] == BACK and "menu_back" or "menu_confirm")
  local scene = rows[screen.at].act(state)
  if rows[screen.at] == LEAVE then screen.at = 1 end
  return scene
end

local function draw_right(text, right, y, colour)
  gfx.text(text, right - neko.measure_text(tostring(text)), y, colour)
end

local function draw_list(online, own)
  local board = online.board
  if not board then
    local failed = online.failed and online.phase == "idle"
    gfx.text(failed and "Can't reach it now." or "Asking for it...", LIST_X, TOP, Colours.GREY)
    return
  end
  for i = 1, Online.TOP do
    local entry, y = board.entries[i], TOP + (i - 1) * LINE_H
    local is_own = entry and own and entry.rank == own.rank
    local colour = is_own and Colours.YELLOW or entry and Colours.WHITE or Colours.WALL_DARK
    if is_own then gfx.rect_fill(LIST_X - 6, y, LIST_W, LINE_H, Colours.WHITE, 0.08) end
    draw_right(i, LETTERS_X - 10, y, entry and Colours.GREY or colour)
    gfx.text(entry and entry.letters or "---", LETTERS_X, y, colour)
    if entry then draw_right(entry.points, POINTS_RIGHT, y, colour) end
  end
end

-- Who the player is there, in up to four short lines.
local function words_about(saved, own)
  local identity = saved.identity
  if not identity.posting then
    return {
      "The most Points in a one-player", "Match, from everyone who posts.",
      "They'd see three letters you pick", "and your best Points.",
    }
  elseif Identity.has_refused_letters(identity) then
    return { "You sign as " .. identity.letters .. ".", "Those letters are refused:", "please pick others." }
  end
  return {
    "You sign as " .. identity.letters .. ".",
    own and ("Your rank is %d, with %d Points."):format(own.rank, own.points) or "Your next Match will be posted.",
    saved.unposted.points > 0 and ("%d Points are still to be sent."):format(saved.unposted.points) or nil,
  }
end

local function draw_menu(screen, rows)
  for i, row in ipairs(rows) do
    local y, is_at = MENU_Y + (i - 1) * LINE_H, i == math.min(screen.at, #rows)
    if is_at then gfx.rect_fill(WORDS_X - 6, y, WORDS_W, LINE_H, Colours.WHITE, 0.08) end
    gfx.text(row.words, WORDS_X, y, is_at and Colours.YELLOW or Colours.WHITE)
  end
end

local function draw_picker(picker, refused)
  local is_refused = LetterPicker.word(picker) == refused
  gfx.text(is_refused and "Those are refused: pick others" or "Sign with three letters", WORDS_X, MENU_Y - 12, Colours.WHITE)
  for place = 1, LetterPicker.OK do
    local x, is_at = WORDS_X + 12 + (place - 1) * LETTER_GAP, place == picker.at
    if is_at then gfx.rect_fill(x - 14, PICKER_Y - 14, 28, 28, Colours.WHITE, 0.12) end
    Text.centred(picker.letters[place] or "OK", x, PICKER_Y, is_at and Colours.YELLOW or Colours.WHITE, 2)
  end
end

function Leaderboard.draw(state)
  EmptyCourt.draw(state)
  gfx.rect_fill(PANEL.x, PANEL.y, PANEL.w, PANEL.h, Colours.BLACK, 0.88)
  gfx.rect(PANEL.x, PANEL.y, PANEL.w, PANEL.h, Colours.WALL_DARK)
  Text.centred("ONLINE TOP " .. Online.TOP, View.WIDTH / 2, TITLE_Y, Colours.CYAN, 2)
  local screen, saved, devices = state.leaderboard, state.saved, state.devices
  local own = Online.own(state.online, saved)
  draw_list(state.online, own)
  for i, words in ipairs(words_about(saved, own)) do gfx.text(words, WORDS_X, TOP + (i - 1) * LINE_H, Colours.WHITE) end
  local prompt
  if screen.picker then
    draw_picker(screen.picker, saved.identity.refused)
    prompt = {
      Controls.prompt(devices, "menu_move"), "turn  ", Controls.prompt(devices, "menu_change"), "move  ",
      Controls.prompt(devices, "confirm"), "next  ", Controls.prompt(devices, "title"), "cancel",
    }
  else
    draw_menu(screen, rows_of(saved.identity))
    prompt = {
      Controls.prompt(devices, "menu_move"), "move  ", Controls.prompt(devices, "confirm"), "choose  ",
      Controls.prompt(devices, "title"), "back",
    }
  end
  Prompt.draw(prompt, View.WIDTH / 2 - Prompt.width(prompt) / 2, PROMPT_Y, Colours.WALL)
end

return Leaderboard
