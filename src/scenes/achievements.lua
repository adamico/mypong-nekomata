-- The Achievements, all on one screen: each one's icon, name and how to get it, greyed while locked. One that counts
-- shows how far it is. It's reached from the title.

local AchievementBook = require("src.achievement_book")
local AchievementIcons = require("src.achievement_icons")
local Colours = require("src.colours")
local Controls = require("src.controls")
local Effects = require("sounds.effects")
local EmptyCourt = require("src.empty_court")
local LIST = require("src.achievement_list")
local Prompt = require("src.prompt")
local Text = require("src.text")
local View = require("src.view")

local Achievements = {}

local PANEL = { x = 8, y = 8, w = 464, h = 254 }
local TITLE_Y, TOP = PANEL.y + 16, PANEL.y + 32
local PROMPT_Y = PANEL.y + PANEL.h - 17
local COLUMN_H, ROW_H, LINE_H = 6, 34, 10 -- six to a column
local LEFT, COLUMN_W = PANEL.x + 8, 226
local WORDS_X, WORDS_W = AchievementIcons.SIZE + 6, 192 -- from a column's left edge

function Achievements.enter(state, from)
  EmptyCourt.enter(state, from)
end

function Achievements.update(state, dt)
  EmptyCourt.update(state, dt)
  local asked = Controls.menu(state.devices)
  if asked.confirm or asked.choice == "title" or asked.choice == "achievements" then
    Effects.play("menu_back")
    return "title"
  end
end

local function with_commas(number)
  return (tostring(number):reverse():gsub("%d%d%d", "%0,"):reverse():gsub("^,", ""))
end

local function draw_right(text, right, y, colour)
  gfx.text(text, right - neko.measure_text(text), y, colour)
end

---@param achievement Achievement
---@param book Achievements.Book
local function draw_one(achievement, book, x, y)
  local is_locked = not book.unlocked[achievement.id]
  local half = AchievementIcons.SIZE // 2
  AchievementIcons.draw(achievement.id, x + half, y + half + 5, is_locked)
  local words_x = x + WORDS_X
  gfx.text(achievement.name, words_x, y, is_locked and Colours.GREY or Colours.YELLOW)
  if achievement.goal then
    local count = with_commas(book.counts[achievement.id] or 0) .. " / " .. with_commas(achievement.goal)
    draw_right(count, words_x + WORDS_W, y, is_locked and Colours.WALL or Colours.WHITE)
  end
  for i, line in ipairs(Text.wrapped(achievement.how, WORDS_W)) do
    gfx.text(line, words_x, y + i * LINE_H, is_locked and Colours.GREY or Colours.WHITE)
  end
end

function Achievements.draw(state)
  EmptyCourt.draw(state)
  gfx.rect_fill(PANEL.x, PANEL.y, PANEL.w, PANEL.h, Colours.BLACK, 0.88)
  gfx.rect(PANEL.x, PANEL.y, PANEL.w, PANEL.h, Colours.WALL_DARK)
  Text.centred("ACHIEVEMENTS", View.WIDTH / 2, TITLE_Y, Colours.CYAN, 2)
  draw_right(AchievementBook.progress(state.saved), LEFT + COLUMN_W + WORDS_X + WORDS_W, TITLE_Y - 6, Colours.WALL)
  for i, achievement in ipairs(LIST) do
    local column, row = (i - 1) // COLUMN_H, (i - 1) % COLUMN_H
    draw_one(achievement, state.achievements, LEFT + column * COLUMN_W, TOP + row * ROW_H)
  end
  local prompt = { Controls.prompt(state.devices, "confirm"), "back to title" }
  Prompt.draw(prompt, View.WIDTH / 2 - Prompt.width(prompt) / 2, PROMPT_Y, Colours.WALL)
end

return Achievements
