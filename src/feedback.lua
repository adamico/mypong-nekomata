-- Turns the Session's events into Sound effects and notices over the Court. How it all looks is in
-- src/impact.lua.
-- Its state is the `feedback` table from `Feedback.new`, kept in `State`.

local Colours = require("src.colours")
local Effects = require("sounds.effects")
local Measures = require("src.measures")
local PLAYER_NAMES = require("src.player_names")
local Text = require("src.text")
local View = require("src.view")

local Feedback = {}

local NOTICE_TIME, NOTICE_FADE, NOTICE_Z = 1.1, 0.33, -3.5
local NOTICE_SCALE, LONG_NOTICE_SCALE, LONG = 3, 2, View.COURT.w * 0.8 -- the widest at full size
-- The Points sound after the Miss or the Ace has been heard, cyan's then orange's.
local POINTS_DELAY, POINTS_GAP = 0.45, 0.12
-- The least time between two sounds of a Ball staying against a Paddle, as in the Omarchy version.
local SIDE_TOUCH_GAP = 0.1

-- A `silent` one shows its notices but plays no Sound effect: Attract mode's.
---@param options? { silent?: boolean }
function Feedback.new(options)
  return { waiting = {}, side_touch_wait = { 0, 0 }, silent = options and options.silent or false }
end

-- Every Sound effect of a Session goes through here.
local function play(feedback, effect, options)
  if not feedback.silent then Effects.play(effect, options) end
end

-- Where on the Court a sound comes from, for `Effects.play`.
local function pan(x)
  return x / Measures.HALF_W
end

local function paddle_pan(paddle)
  return pan(paddle.side * Measures.PADDLE_X)
end

-- Shows a line of text over the Court for a moment, or for `time` seconds, from `delay` seconds from now if
-- it's given.
---@param delay? number
---@param time? number
function Feedback.notice(feedback, text, delay, time)
  feedback.notice = { text = text, left = time or NOTICE_TIME, wait = delay or 0 }
end

local function play_later(feedback, delay, effect, options)
  table.insert(feedback.waiting, { left = delay, effect = effect, options = options })
end

local function play_points(feedback, event)
  local delay = POINTS_DELAY
  for player, points in ipairs(event.earned) do
    if points > 0 then
      play_later(feedback, delay, "points", { pan = player == 1 and -0.4 or 0.4 })
      delay = delay + POINTS_GAP
    end
  end
end

-- Whether a Miss is bad news to whoever listens: a lone player's own. When two play, one of them scored.
local function is_lost(event, sides)
  return sides[event.player] == "player" and sides[3 - event.player] ~= "player"
end

-- The sound of a Side touch, again and again while the Ball stays against the Paddle.
local function play_side_touch(feedback, event)
  local player = event.paddle.player
  if feedback.side_touch_wait[player] > 0 then return end
  feedback.side_touch_wait[player] = SIDE_TOUCH_GAP
  play(feedback, "side_touch", { pan = pan(event.x) })
end

-- What each event does, by its `type`.
local REACTIONS = {
  serves_in = function(feedback) play(feedback, "opening", { arrival = 1 }) end,
  paddles_in = function(feedback) play(feedback, "opening", { arrival = 2 }) end,
  ball_in = function(feedback) play(feedback, "opening", { arrival = 3 }) end,
  served = function(feedback) play(feedback, "serve") end,
  twist = function(feedback, event) play(feedback, "twist", { wind_up = 1, pan = paddle_pan(event.paddle) }) end,
  wind_up = function(feedback, event)
    play(feedback, "twist", { wind_up = event.step, pan = paddle_pan(event.paddle) })
  end,
  swing = function(feedback, event) play(feedback, "swing", { pan = paddle_pan(event.paddle) }) end,
  wall = function(feedback, event) play(feedback, "wall_bounce", { pan = pan(event.x) }) end,
  end_wall = function(feedback, event) play(feedback, "wall_bounce", { pan = event.side }) end,
  shield_save = function(feedback, event) play(feedback, "shield_save", { pan = event.side }) end,
  catch = function(feedback, event) play(feedback, "catch", { pan = pan(event.x) }) end,
  let_go = function() end, -- its Return sounds
  pickup_appeared = function(feedback) play(feedback, "pickup_appeared") end,
  pickup_collected = function(feedback) play(feedback, "pickup_collected") end,
  ["return"] = function(feedback, event, session)
    local effect = event.kind == "plain" and "plain_return" or event.kind
    play(feedback, effect, {
      pan = pan(event.x), speed_steps = session.rally.steps, wind_up = event.kind == "smash" and event.wound or nil,
    })
  end,
  side_touch = play_side_touch,
  stagger = function(feedback, event) play(feedback, "stagger", { pan = paddle_pan(event.paddle) }) end,
  ace = function(feedback, event)
    play(feedback, "ace", { pan = event.side })
    play_points(feedback, event)
  end,
  miss = function(feedback, event, session)
    play(feedback, is_lost(event, session.sides) and "miss" or "rally_won", { pan = event.side })
    play_points(feedback, event)
  end,
  split = function() end, -- collecting it has just sounded
  lost_ball = function(feedback, event)
    play(feedback, "ace", { pan = event.side }) -- it pays the same
    play_points(feedback, event)
    local winner = 3 - event.player
    Feedback.notice(feedback, ("LOST BALL: %s +%d"):format(PLAYER_NAMES[winner], event.earned[winner]))
  end,
  extra_serve = function(feedback)
    play(feedback, "opening", { arrival = 3 }) -- the Ball arrives once more
    Feedback.notice(feedback, "EXTRA SERVE")
  end,
  finished = function(feedback) play(feedback, "match_end") end,
}

-- Plays the events of one step of `session`, just after it.
function Feedback.react(feedback, events, session)
  for _, event in ipairs(events) do REACTIONS[event.type](feedback, event, session) end
end

-- One frame of `dt`.
function Feedback.update(feedback, dt)
  local still_waiting = {}
  for _, sound in ipairs(feedback.waiting) do
    sound.left = sound.left - dt
    if sound.left <= 0 then play(feedback, sound.effect, sound.options) else table.insert(still_waiting, sound) end
  end
  feedback.waiting = still_waiting
  for player, wait in ipairs(feedback.side_touch_wait) do feedback.side_touch_wait[player] = wait - dt end
  local notice = feedback.notice
  if notice and notice.wait > 0 then
    notice.wait = notice.wait - dt
  elseif notice then
    notice.left = notice.left - dt
    if notice.left <= 0 then feedback.notice = nil end
  end
end

-- What shows over the Court.
function Feedback.draw(feedback)
  local notice = feedback.notice
  if not notice or notice.wait > 0 then return end
  local x, y = View.to_screen(0, NOTICE_Z)
  local scale = neko.measure_text(notice.text, NOTICE_SCALE) > LONG and LONG_NOTICE_SCALE or NOTICE_SCALE
  Text.centred(notice.text, x, y, Colours.YELLOW, scale, math.min(1, notice.left / NOTICE_FADE))
end

return Feedback
