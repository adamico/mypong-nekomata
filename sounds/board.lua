-- What the soundboard is doing: the version chosen for each Sound effect, where the next sound
-- comes from, and the cues still to play.

local Effects = require("effects")
local MadeUpRally = require("made_up_rally")
local Picks = require("picks")

local STEP_GAP = 0.45 -- seconds between the sounds of `play_steps`

---@class Board
---@field row integer               the selected Sound effect, in Effects.LIST
---@field chosen table<string, string> the version chosen for each
---@field step table<string, integer>  which of its `values` each one plays at
---@field pan number                where sounds come from, -1 to 1
---@field cues table[]|nil          the sounds playing in turn, each with when (`at`)
---@field next_cue integer
---@field time number               seconds since the first cue
---@field rally boolean             the cues are the made-up Rally's
local Board = {}
Board.__index = Board

function Board.new()
  local chosen, step = {}, {}
  for _, effect in ipairs(Effects.LIST) do chosen[effect.key], step[effect.key] = Picks[effect.key], 1 end
  return setmetatable({ row = 1, chosen = chosen, step = step, pan = 0, next_cue = 1, time = 0, rally = false }, Board)
end

function Board:effect()
  return Effects.LIST[self.row]
end

-- The options of the selected Sound effect at one of its `values`.
local function options_at(board, step)
  local effect = board:effect()
  local options = { version = board.chosen[effect.key], pan = board.pan }
  if effect.by then options[effect.by] = effect.values[step] end
  return options
end

function Board:stop()
  self.cues, self.rally = nil, false
  synth.stop_all()
end

-- Plays the selected Sound effect as set.
function Board:play()
  self:stop()
  local key = self:effect().key
  Effects.play(key, options_at(self, self.step[key]))
end

-- Selects a Sound effect and one of its versions, and plays it, or lets the Rally go on with it.
function Board:choose(row, version)
  self.row = row
  self.chosen[self:effect().key] = version
  if not self.rally then self:play() end
end

function Board:move_row(by)
  self.row = (self.row - 1 + by) % #Effects.LIST + 1
end

-- Chooses the version `by` places along, going round.
function Board:move_version(by)
  local effect = self:effect()
  for i, version in ipairs(effect.versions) do
    if version == self.chosen[effect.key] then
      self:choose(self.row, effect.versions[(i - 1 + by) % #effect.versions + 1])
      return
    end
  end
end

function Board:set_pan(pan)
  self.pan = pan
  self:play()
end

function Board:set_step(step)
  self.step[self:effect().key] = step
  self:play()
end

function Board:next_step()
  local effect = self:effect()
  if effect.by then self:set_step(self.step[effect.key] % #effect.values + 1) end
end

local function start_cues(board, cues, rally)
  board:stop()
  board.cues, board.next_cue, board.time, board.rally = cues, 1, 0, rally
end

-- Plays the selected Sound effect at each of its `values` in turn, such as a Plain Return at
-- rising speeds.
function Board:play_steps()
  local effect, cues = self:effect(), {}
  if not effect.by then return end
  for step in ipairs(effect.values) do
    local cue = options_at(self, step)
    cue.at, cue.effect = (step - 1) * STEP_GAP, effect.key
    table.insert(cues, cue)
  end
  start_cues(self, cues, false)
end

-- Starts the made-up Rally, or stops it.
function Board:toggle_rally()
  if self.rally then self:stop() else start_cues(self, MadeUpRally, true) end
end

-- One frame: plays the cues that are due. The Rally follows a version chosen on the way.
function Board:update(dt)
  if not self.cues then return end
  while self.cues[self.next_cue] and self.cues[self.next_cue].at <= self.time do
    local cue = self.cues[self.next_cue]
    Effects.play(cue.effect, setmetatable({ version = self.chosen[cue.effect] }, { __index = cue }))
    self.next_cue = self.next_cue + 1
  end
  if self.next_cue > #self.cues then self.cues, self.rally = nil, false end
  self.time = self.time + dt
end

-- The Sound effect that played last among the cues, or nil.
function Board:playing()
  local cue = self.cues and self.cues[self.next_cue - 1]
  return cue and cue.effect
end

return Board
