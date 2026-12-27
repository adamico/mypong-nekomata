-- The CPU opponents of a Session, one for each side the CPU plays: it asks each for its input, and
-- tells it what happened. It shares the Session's random numbers, so a seed gives the same Match again
-- (ADR-0017).
--
-- At the Adaptive CPU level they follow the `adaptive` state given, and only the CPU opponent of a
-- one-player Match learns into it. Saving it is up to the caller: `learnt` is what to save.

local Adaptive = require("src.adaptive")
local Cpu = require("src.cpu")

---@class CpuSides
---@field cpus table<integer, Cpu> by the player whose Paddle it plays
---@field private learner? Cpu     the one that learns, if there is one
local CpuSides = {}
CpuSides.__index = CpuSides

---@class CpuSides.Options
---@field kind string          the Session's kind
---@field sides Session.Side[]
---@field level? integer       the CPU level, when the CPU plays a side: a fixed one, or Adaptive.LEVEL
---@field adaptive? Adaptive   for the Adaptive CPU level
---@field random fun(): number the Session's

---@param options CpuSides.Options
function CpuSides.new(options)
  local sides, cpus, learner = options.sides, {}, nil
  local is_adaptive = options.level == Adaptive.LEVEL
  for player, who in ipairs(sides) do
    if who == "cpu" then
      local learns = is_adaptive and options.kind == "match" and sides[3 - player] == "player"
      cpus[player] = Cpu.new({
        level = options.level, adaptive = is_adaptive and options.adaptive or nil, learns = learns, random = options.random,
      })
      if learns then learner = cpus[player] end
    end
  end
  return setmetatable({ cpus = cpus, learner = learner }, CpuSides)
end

-- The inputs for `session`'s next step: `inputs`, with each CPU side's its CPU opponent's own. In a
-- Smash's hitstop inputs go unread, and asking would draw random numbers (ADR-0015).
---@param session Session
---@param inputs Paddle.Input[]
function CpuSides:inputs(session, inputs, dt)
  if session.hitstop > 0 then return inputs end
  local all = {}
  for player, input in ipairs(inputs) do
    local cpu = self.cpus[player]
    all[player] = cpu and cpu:think({
      ball = session.ball, me = session.paddles[player], opponent = session.paddles[3 - player],
      rally = session.rally, in_rally = session.phase == "rally",
    }, dt) or input
  end
  return all
end

---@class CpuSides.Change a CPU opponent that now plays nearest to another CPU level
---@field player integer
---@field level string     its new level's name
---@field steps_up boolean or it eases off

-- Tells each CPU opponent what happened in the Session's last step. Returns the changes of level.
---@return CpuSides.Change[]
function CpuSides:react(events)
  local changes = {}
  for _, event in ipairs(events) do
    local touched = event.paddle and self.cpus[event.paddle.player]
    if touched then touched:touched(event) end
    if event.type == "miss" or event.type == "ace" then
      for player = 1, 2 do
        local cpu, lost = self.cpus[player], event.player == player
        local level = cpu and cpu:rally_over(lost, event.type == "ace")
        if level then table.insert(changes, { player = player, level = level, steps_up = lost }) end
      end
    end
  end
  return changes
end

-- What the CPU opponent of a one-player Match knows by now, to keep between visits; nil if none learns.
---@return Adaptive.Kept?
function CpuSides:learnt()
  return self.learner and self.learner.adaptive:kept()
end

return CpuSides
