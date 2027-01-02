-- The pop-up that says which Achievement was unlocked, its icon and its name, one at a time: once the Rally is over, or on
-- the end screen. What doesn't fit before the next Serve waits in the library's book (src/achievement_book.lua) for the next
-- pause. Its state is `State.popup`.

local AchievementIcons = require("src.achievement_icons")
local Clock = require("src.clock")
local Colours = require("src.colours")
local Effects = require("sounds.effects")
local Library = require("libraries.achievements")
local View = require("src.view")

local AchievementPopup = {}

-- How long one shows, and the quiet before each, in seconds. Together they fit between two Rallies of a Match.
local TIME, GAP = 1.35, 0.25
-- When its Sound effect plays, in seconds since it began: after those of the Points.
local SOUND_AT = 0.5
-- A frame can leave this much of its time for the next one's rules step: see src/clock.lua.
local LATE = Clock.STEP

local SLIDE = 0.15 -- how long it takes to come in, and to leave, in seconds
local PAD, WORDS_GAP = 2, 6 -- around the icon, and from the icon to the name, in pixels
local COURT_X = View.to_screen(0, 0)
local COURT_BOTTOM = View.COURT.y + View.COURT.h - 3 -- where its bottom edge stays
local TOP_Y = View.COURT.y - 1 -- its top edge on the end screen
local SIDE_X = 90 -- from the Net to its middle: clear of the Rally length and the Paddles

---@class AchievementPopup
---@field wait number seconds of quiet still to come
---@field age number  seconds since the one shown began
---@field shown? { id: string, name: string }
---@field cut_short? { id: string, name: string } the one a change of scene took away before its Sound effect, which is told again first

-- None shows, as the game starts or the saved data was cleared.
function AchievementPopup.start(state)
  state.popup = { wait = GAP, age = 0 }
end

-- Enters a scene that tells them. One that the last such scene had yet to tell with its Sound effect starts again.
function AchievementPopup.enter(state)
  local last = state.popup
  AchievementPopup.start(state)
  local was_heard = last and last.shown and last.age >= SOUND_AT
  state.popup.cut_short = last and not was_heard and (last.shown or last.cut_short) or nil
end

-- The name of the Achievement that's being told, or nil.
---@return string?
function AchievementPopup.showing(state)
  local shown = state.popup.shown
  return shown and shown.name
end

-- Takes the next one to tell, if there is one.
local function take_next(state)
  local popup = state.popup
  local again = popup.cut_short
  popup.cut_short = nil
  if again then return again end
  local achievement = Library.next_unlocked(state.achievements)
  return achievement and { id = achievement.id, name = achievement.name }
end

-- One frame of `dt` seconds, after the Session's. `left` is how long until the next Serve, or nil when none may begin.
---@param left? number
function AchievementPopup.update(state, dt, left)
  local popup = state.popup
  if popup.shown then
    local before = popup.age
    popup.age = before + dt
    if before < SOUND_AT and popup.age >= SOUND_AT then Effects.play("achievement_unlocked") end
    if popup.age >= TIME then popup.shown, popup.wait = nil, GAP end
  elseif left and left >= TIME + LATE and state.session:only_player() then
    popup.wait = popup.wait - dt
    if popup.wait > 0 then return end
    popup.shown, popup.age = take_next(state), 0
  else
    popup.wait = GAP
  end
end

-- The panel with its middle at `x` and its top at `top`, come in from `off` pixels further down, or up below 0. `pad` is
-- the room around the icon.
local function draw_panel(popup, x, top, off, pad)
  local shown = popup.shown
  if not shown then return end
  local out = 1 - math.min(1, popup.age / SLIDE, (TIME - popup.age) / SLIDE)
  local width, text_h = neko.measure_text(shown.name)
  local words_x, height = pad + AchievementIcons.SIZE + WORDS_GAP, AchievementIcons.SIZE + pad * 2
  width = words_x + width + 7
  local left = util.round(x - width / 2)
  top = util.round(top + off * out * out)
  gfx.rect_fill(left, top, width, height, Colours.BLACK, 0.9)
  gfx.rect(left, top, width, height, Colours.YELLOW)
  AchievementIcons.draw(shown.id, left + pad + AchievementIcons.SIZE // 2, top + height // 2)
  gfx.text(shown.name, left + words_x, util.round(top + (height - text_h) / 2), Colours.WHITE)
end

-- At the bottom of the Court, on the player's side, between two Rallies.
function AchievementPopup.draw_on_court(state)
  local player = state.session:only_player()
  if not player then return end
  local top = COURT_BOTTOM - AchievementIcons.SIZE - PAD * 2
  draw_panel(state.popup, COURT_X + state.session.paddles[player].side * SIDE_X, top, 60, PAD)
end

-- Along the top edge of the end screen, between the Serves left and the Points on the Court's floor. They're 23 pixels
-- apart, so here the panel is no higher than the icon.
function AchievementPopup.draw_at_top(state)
  draw_panel(state.popup, COURT_X, TOP_Y, -60, 0)
end

return AchievementPopup
