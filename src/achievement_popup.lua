-- The pop-up that says which Achievement was unlocked, its icon and its name, one at a time: once the Rally is over, or on
-- the end screen. What doesn't fit before the next Serve waits in the library's book (src/achievement_book.lua) for the next
-- pause. Its state is `State.popup`.

local AchievementIcons = require("src.achievement_icons")
local Clock = require("src.clock")
local Colours = require("src.colours")
local Effects = require("sounds.effects")
local Library = require("libraries.achievements")
local Saved = require("src.saved")
local View = require("src.view")

local AchievementPopup = {}

-- How long one shows, and the quiet before each, in seconds. Together they fit between two Rallies of a Match.
local TIME, GAP = 1.35, 0.25
-- When its Sound effect plays, in seconds since it began: after those of the Points.
local SOUND_AT = 0.5
-- A frame can leave this much of its time for the next one's rules step: see src/clock.lua.
local LATE = Clock.STEP

local SLIDE = 0.15 -- how long it takes to come in, and to leave, in seconds
local PAD, WORDS_X = 2, AchievementIcons.SIZE + 8 -- around the icon, and from the panel's left edge, in pixels
local HEIGHT = AchievementIcons.SIZE + PAD * 2
local COURT_X = View.to_screen(0, 0)
local COURT_BOTTOM = View.COURT.y + View.COURT.h - 3 -- where its bottom edge stays
local SIDE_X = 90 -- from the Net to its middle: clear of the Rally length and the Paddles

---@class AchievementPopup
---@field wait number seconds of quiet still to come
---@field age number  seconds since the one shown began
---@field shown? { id: string, name: string }
---@field cut_short? { id: string, name: string } the one a change of scene took away, which is told again first

-- None shows, as the game starts or the saved data was cleared.
function AchievementPopup.start(state)
  state.popup = { wait = GAP, age = 0 }
end

-- Enters a scene that tells them. One that was still shown in the last such scene starts again.
function AchievementPopup.enter(state)
  local last = state.popup
  AchievementPopup.start(state)
  state.popup.cut_short = last and (last.shown or last.cut_short)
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
  if not achievement then return nil end
  Saved.store(state.saved) -- one that an update unlocked isn't in the file yet
  return { id = achievement.id, name = achievement.name }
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

-- The panel around (`x`, `y`), come in from `off` pixels further down, or up below 0.
local function draw_panel(popup, x, y, off)
  local shown = popup.shown
  if not shown then return end
  local out = 1 - math.min(1, popup.age / SLIDE, (TIME - popup.age) / SLIDE)
  local width, text_h = neko.measure_text(shown.name)
  width = WORDS_X + width + 7
  local left, top = util.round(x - width / 2), util.round(y - HEIGHT / 2 + off * out * out)
  gfx.rect_fill(left, top, width, HEIGHT, Colours.BLACK, 0.9)
  gfx.rect(left, top, width, HEIGHT, Colours.YELLOW)
  AchievementIcons.draw(shown.id, left + PAD + AchievementIcons.SIZE // 2, top + HEIGHT // 2)
  gfx.text(shown.name, left + WORDS_X, util.round(top + (HEIGHT - text_h) / 2), Colours.WHITE)
end

-- At the bottom of the Court, on the player's side, between two Rallies.
function AchievementPopup.draw_on_court(state)
  local player = state.session:only_player()
  if not player then return end
  draw_panel(state.popup, COURT_X + state.session.paddles[player].side * SIDE_X, COURT_BOTTOM - HEIGHT / 2, 60)
end

-- Along the top edge of the end screen: it just fits between the Serves left and the Points.
function AchievementPopup.draw_at_top(state)
  draw_panel(state.popup, COURT_X, View.COURT.y - 5 + HEIGHT / 2, -60)
end

return AchievementPopup
