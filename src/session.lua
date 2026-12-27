-- One run of play: the one module that runs the rules. Each step takes both players' inputs and
-- returns what happened as events. So far it's an endless run of Serves on a Court with two
-- players: the Match, the Opening and the other kinds come with #4.
--
-- The events, by `type`, are the Court's (src/court.lua) and:
--   twist      begun by `paddle`
--   wind_up    of `paddle`'s Twist to its next `step`
--   swing      begun by `paddle`
--   served     towards `side`

local Court = require("src.court")
local Paddle = require("src.paddle")
local Rally = require("src.rally")

local SERVE_PAUSE, OUT_PAUSE = 1, 0.8
-- How long a Smash freezes play: part of the rules, so never the engine's own (ADR-0017).
local SMASH_HITSTOP = 0.03

---@class Session.Ball
---@field x number
---@field z number
---@field vx number
---@field vz number
---@field prev_x number where it was at the start of the last step: the drawing blends from here
---@field prev_z number

---@class Session
---@field phase "serve"|"rally"|"out"
---@field phase_left number  seconds left in the phase, unless it's a Rally
---@field hitstop number     seconds play stays frozen after a Smash
---@field ball Session.Ball
---@field paddles Paddle[]   cyan's, then orange's
---@field rally Rally
---@field court Court
---@field serve_to integer   the side the next Serve goes to
---@field random fun(): number numbers from 0 to 1, the only ones the rules use
local Session = {}
Session.__index = Session

-- The Ball waits at the centre for the next Serve.
local function new_serve(session)
  session.phase, session.phase_left = "serve", SERVE_PAUSE
  session.ball = { x = 0, z = 0, vx = 0, vz = 0, prev_x = 0, prev_z = 0 }
  session.rally:serve(false)
end

function Session.new(options)
  local rally = Rally.new()
  local session = setmetatable({
    paddles = { Paddle.new(-1), Paddle.new(1) },
    rally = rally, court = Court.new(rally), serve_to = -1, hitstop = 0,
    random = options.random,
  }, Session)
  new_serve(session)
  return session
end

local function launch(session, events)
  session.phase = "rally"
  session.ball.vx = session.serve_to * session.rally.speed
  -- Two numbers in this order, as the Omarchy version draws them.
  local along = 0.6 + session.random() * 3.1
  session.ball.vz = along * (session.random() < 0.5 and -1 or 1)
  table.insert(events, { type = "served", side = session.serve_to })
end

local function step_paddle(paddle, input, dt, events)
  local outcome = paddle:step(input, dt)
  if outcome.began then table.insert(events, { type = "twist", paddle = paddle }) end
  if outcome.stepped > 0 then table.insert(events, { type = "wind_up", paddle = paddle, step = outcome.stepped }) end
  if outcome.swung then table.insert(events, { type = "swing", paddle = paddle }) end
end

local function play_court(session, dt, events)
  for _, event in ipairs(session.court:step(session.ball, session.paddles, dt)) do
    table.insert(events, event)
    if event.type == "return" and event.kind == "smash" then
      session.hitstop = SMASH_HITSTOP
    elseif event.type == "left" then
      session.phase, session.phase_left = "out", OUT_PAUSE
      session.serve_to = event.side
      session.rally:ball_left()
    end
  end
end

-- One rules step of `dt` with each player's input; returns its events. In a Smash's hitstop
-- nothing moves, and Fire and the directions go unread until it ends.
---@param inputs Paddle.Input[]
function Session:step(inputs, dt)
  local events = {}
  local ball = self.ball
  ball.prev_x, ball.prev_z = ball.x, ball.z
  for _, paddle in ipairs(self.paddles) do paddle:hold() end
  if self.hitstop > 0 then
    self.hitstop = self.hitstop - dt
    return events
  end
  for i, paddle in ipairs(self.paddles) do step_paddle(paddle, inputs[i], dt, events) end
  if self.phase == "rally" then
    play_court(self, dt, events)
    return events
  end
  self.phase_left = self.phase_left - dt
  if self.phase_left > 0 then return events end
  if self.phase == "serve" then launch(self, events) else new_serve(self) end
  return events
end

return Session
