-- Reads a recorded Match: what the Omarchy version did at every step, as tools/record_matches.js
-- wrote it to tests/recordings/. The first line is a comment and the second holds what it was
-- recorded with. After that, each line is a step's number, then what changed in it:
--
--   412 ball.vx=-7.5 cyan.points=20 in2.dir=1 !miss player=1 side=-1 z=3.25
--   600 >faster rally.steps=1 ball.vx=11.25
--
-- `in1` and `in2` are the players' inputs, cyan's and orange's; the rest is how things stand.
-- A step in which nothing changed but by coasting has no line: outside a Smash's hitstop (`frozen`), the
-- Ball in a Rally and the Paddles go on at their speed. Each `!` begins an event, with its fields, and each
-- `>` is one of the Playground's own controls, pressed before the step. Step 0 is
-- how things stand before the first step. Numbers have all their digits, so nothing is lost.

local DT = require("tests.support").DT

local FOLDER = "tests/recordings/"

---@class Recording
---@field name string
---@field setup table<string, any>  what it was recorded with
---@field at integer                the step it has been read up to
---@field state table<string, any>  how things stood after that step, such as `ball.x`
---@field inputs Paddle.Input[]    the players' inputs in that step
---@field events table[]            what happened in it
---@field controls string[]       the Playground's own controls pressed just before it
---@field private lines string[]    the lines of the steps
---@field private line integer      the next one to read
local Recording = {}
Recording.__index = Recording

local WORDS = { ["true"] = true, ["false"] = false }

local function value_of(text)
  if text == "none" then return nil end
  if WORDS[text] ~= nil then return WORDS[text] end
  return tonumber(text) or text
end

-- Reads one step's changes, or the setup's line, into the recording.
local function read_fields(recording, text, into)
  for word in text:gmatch("%S+") do
    local type, control = word:match("^!(.+)"), word:match("^>(.+)")
    if control then
      table.insert(recording.controls, control)
    elseif type then
      into = { type = type }
      table.insert(recording.events, into)
    else
      local key, value = word:match("^([^=]+)=(.*)$")
      local player, field = key:match("^in(%d)%.(.+)$")
      if player then
        recording.inputs[tonumber(player)][field] = value_of(value)
      else
        into[key] = value_of(value)
      end
    end
  end
end

-- The names of all the recordings.
function Recording.names()
  local names = {}
  for name in io.lines(FOLDER .. "index.txt") do table.insert(names, name) end
  return names
end

function Recording.open(name)
  local lines = {}
  for line in io.lines(FOLDER .. name .. ".txt") do table.insert(lines, line) end
  local recording = setmetatable({
    name = name, setup = {}, at = -1, state = {}, inputs = { {}, {} }, events = {}, controls = {}, lines = lines, line = 3,
  }, Recording)
  read_fields(recording, lines[2], recording.setup)
  recording:next()
  return recording
end

local function coast(state)
  if state.frozen then return end
  if state.phase == "rally" then
    state["ball.x"] = state["ball.x"] + state["ball.vx"] * DT
    state["ball.z"] = state["ball.z"] + state["ball.vz"] * DT
  end
  state["cyan.z"] = state["cyan.z"] + state["cyan.vz"] * DT
  state["orange.z"] = state["orange.z"] + state["orange.vz"] * DT
end

-- Reads one more step; false after the last.
function Recording:next()
  if self.at == self.setup.steps then return false end
  self.at, self.events, self.controls = self.at + 1, {}, {}
  if self.at > 0 then coast(self.state) end
  local step, changes = (self.lines[self.line] or ""):match("^(%d+)(.*)$")
  if tonumber(step) == self.at then
    read_fields(self, changes, self.state)
    self.line = self.line + 1
  end
  return true
end

return Recording
