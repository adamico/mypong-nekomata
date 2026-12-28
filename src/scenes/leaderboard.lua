-- The online leaderboard: the top 10 on the left, and on the right who the player is there, with a menu to
-- start posting, pick other letters or stop. It's reached from the title and from the end screen.

local Colours = require("src.colours")
local Controls = require("src.controls")
local Effects = require("sounds.effects")
local EmptyCourt = require("src.empty_court")
local Library = require("libraries.leaderboard")
local Prompt = require("src.prompt")
local Text = require("src.text")
local View = require("src.view")

local Leaderboard = {}

local PANEL = { x = 40, y = 25, w = 400, h = 220 }
local PLACES = 10 -- the library reads no more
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
  state.leaderboard.picker = Library.new_picker(state.online.player.letters)
end

local JOIN = { words = "Post my Points", act = pick_letters }
local RENAME = { words = "Change my letters", act = pick_letters }
local LEAVE = { words = "Stop posting", act = function(state) Library.leave(state.online) end }
local BACK = { words = "Back", act = function(state) return state.leaderboard.back_to end }

-- The menu's rows now. Each has what choosing it does, which may return the scene to go to.
local function rows_of(player)
  return player.posting and { RENAME, LEAVE, BACK } or { JOIN, BACK }
end

local function update_picker(state, asked)
  local screen = state.leaderboard
  if asked.choice == "title" then
    screen.picker = nil
    Effects.play("menu_back")
    return
  end
  local picker = screen.picker
  local was_slot, was_word = picker.slot, Library.word(picker)
  Library.turn(picker, -asked.move) -- up is the next letter
  Library.move(picker, asked.change)
  local letters = asked.confirm and Library.confirm(picker)
  if letters and not Library.sign(state.online, letters) then return end -- the server refused them
  if asked.confirm then
    Effects.play("menu_confirm")
  elseif picker.slot ~= was_slot or Library.word(picker) ~= was_word then
    Effects.play("menu_move")
  end
  if not letters then return end
  screen.picker, screen.at = nil, #rows_of({ posting = true })
end

function Leaderboard.update(state, dt)
  EmptyCourt.update(state, dt)
  Library.want_list(state.online)
  local screen, asked = state.leaderboard, Controls.menu(state.devices)
  if screen.picker then return update_picker(state, asked) end
  if asked.choice == "title" or asked.choice == "leaderboard" then
    Effects.play("menu_back")
    return screen.back_to
  end
  local rows = rows_of(state.online.player)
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

local function draw_list(online)
  local list, own = online.list, online.list and online.list.own
  if not list then
    local failed = online.phase == "idle" and online.pause > 0 -- the last connection brought none, also when the server was too busy
    gfx.text(failed and "Can't reach it now." or "Asking for it...", LIST_X, TOP, Colours.GREY)
    return
  end
  for i = 1, PLACES do
    local entry, y = list.entries[i], TOP + (i - 1) * LINE_H
    local is_own = entry and own and entry.rank == own.rank
    local colour = is_own and Colours.YELLOW or entry and Colours.WHITE or Colours.WALL_DARK
    if is_own then gfx.rect_fill(LIST_X - 6, y, LIST_W, LINE_H, Colours.WHITE, 0.08) end
    draw_right(i, LETTERS_X - 10, y, entry and Colours.GREY or colour)
    gfx.text(entry and entry.letters or "---", LETTERS_X, y, colour)
    if entry then draw_right(entry.score, POINTS_RIGHT, y, colour) end
  end
end

-- Who the player is there, in up to four short lines.
local function words_about(online)
  local player, own, unsent = online.player, online.list and online.list.own, online.unsent
  if not player.posting then
    return {
      "The most Points in a one-player", "Match, from everyone who posts.",
      "They'd see three letters you pick", "and your best Points.",
    }
  elseif Library.needs_letters(online) then
    return { "You sign as " .. player.letters .. ".", "Those letters are refused:", "please pick others." }
  end
  return {
    "You sign as " .. player.letters .. ".",
    own and ("Your rank is %d, with %d Points."):format(own.rank, own.score) or "Your next Match will be posted.",
    unsent and ("%d Points are still to be sent."):format(unsent.score) or nil,
  }
end

local function draw_menu(screen, rows)
  for i, row in ipairs(rows) do
    local y, is_at = MENU_Y + (i - 1) * LINE_H, i == math.min(screen.at, #rows)
    if is_at then gfx.rect_fill(WORDS_X - 6, y, WORDS_W, LINE_H, Colours.WHITE, 0.08) end
    gfx.text(row.words, WORDS_X, y, is_at and Colours.YELLOW or Colours.WHITE)
  end
end

local function are_refused(player, letters)
  for _, refused in ipairs(player.refused) do
    if refused == letters then return true end
  end
  return false
end

local function draw_picker(picker, player)
  local is_refused = are_refused(player, Library.word(picker))
  gfx.text(is_refused and "Those are refused: pick others" or "Sign with three letters", WORDS_X, MENU_Y - 12, Colours.WHITE)
  for place = 1, Library.OK do
    local x, is_at = WORDS_X + 12 + (place - 1) * LETTER_GAP, place == picker.slot
    if is_at then gfx.rect_fill(x - 14, PICKER_Y - 14, 28, 28, Colours.WHITE, 0.12) end
    Text.centred(picker.letters[place] or "OK", x, PICKER_Y, is_at and Colours.YELLOW or Colours.WHITE, 2)
  end
end

function Leaderboard.draw(state)
  EmptyCourt.draw(state)
  gfx.rect_fill(PANEL.x, PANEL.y, PANEL.w, PANEL.h, Colours.BLACK, 0.88)
  gfx.rect(PANEL.x, PANEL.y, PANEL.w, PANEL.h, Colours.WALL_DARK)
  Text.centred("ONLINE TOP " .. PLACES, View.WIDTH / 2, TITLE_Y, Colours.CYAN, 2)
  local screen, online, devices = state.leaderboard, state.online, state.devices
  draw_list(online)
  for i, words in ipairs(words_about(online)) do gfx.text(words, WORDS_X, TOP + (i - 1) * LINE_H, Colours.WHITE) end
  local prompt
  if screen.picker then
    draw_picker(screen.picker, online.player)
    prompt = {
      Controls.prompt(devices, "menu_move"), "turn  ", Controls.prompt(devices, "menu_change"), "move  ",
      Controls.prompt(devices, "confirm"), "next  ", Controls.prompt(devices, "title"), "cancel",
    }
  else
    draw_menu(screen, rows_of(online.player))
    prompt = {
      Controls.prompt(devices, "menu_move"), "move  ", Controls.prompt(devices, "confirm"), "choose  ",
      Controls.prompt(devices, "title"), "back",
    }
  end
  Prompt.draw(prompt, View.WIDTH / 2 - Prompt.width(prompt) / 2, PROMPT_Y, Colours.WALL)
end

return Leaderboard
