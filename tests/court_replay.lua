-- Replays a recording of the Playground on the rules the Session is made of, until it can run a
-- Playground itself (#8). What the Session would decide comes from the recording: when the Paddles
-- may move, the Serve and a Smash's hitstop. So only the Ball, the Paddles, the Rally and the
-- Court's events are compared.

local Court = require("src.court")
local Paddle = require("src.paddle")
local Rally = require("src.rally")
local T = require("tests.support")

local COURT_EVENTS = { wall = true, end_wall = true, ["return"] = true, side_touch = true, stagger = true }
local LEFT_OUT = { phase = true, frozen = true, serve_to = true, pattern = true }

---@class CourtReplay
---@field private recording Recording
---@field private paddles_in boolean
---@field private phase string    the recorded one after the last step
---@field private frozen boolean  the same
local CourtReplay = {}
CourtReplay.__index = CourtReplay

function CourtReplay.new(recording)
  local rally = Rally.new()
  return setmetatable({
    recording = recording, rally = rally, court = Court.new(rally, { end_walls = true }),
    paddles = { Paddle.new(-1), Paddle.new(1) }, ball = { x = 0, z = 0, vx = 0, vz = 0 },
    paddles_in = false, phase = recording.state.phase, frozen = recording.state.frozen,
  }, CourtReplay)
end

-- One step, once the recording has been read up to it.
function CourtReplay:step(inputs)
  local recorded = self.recording.state
  local phase, frozen, events = self.phase, self.frozen, {}
  self.phase, self.frozen = recorded.phase, recorded.frozen
  for _, paddle in ipairs(self.paddles) do paddle:hold() end
  if frozen then return events end
  for _, event in ipairs(self.recording.events) do
    if event.type == "paddles_in" then self.paddles_in = true end
    if event.type == "served" then self.ball.vx, self.ball.vz = recorded["ball.vx"], recorded["ball.vz"] end
  end
  if self.paddles_in then
    for i, paddle in ipairs(self.paddles) do paddle:step(inputs[i], T.DT) end
  end
  if phase == "rally" then events = self.court:step(self.ball, self.paddles, T.DT) end
  return events
end

function CourtReplay:expected_events()
  local events = {}
  for _, event in ipairs(self.recording.events) do
    if COURT_EVENTS[event.type] then table.insert(events, event) end
  end
  return events
end

function CourtReplay:expected_state()
  local state = {}
  for name, value in pairs(self.recording.state) do
    if not LEFT_OUT[name] then state[name] = value end
  end
  return state
end

return CourtReplay
