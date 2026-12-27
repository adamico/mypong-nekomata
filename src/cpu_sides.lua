-- The CPU opponents of a Session, one for each side the CPU plays: it asks each for its input. It
-- shares the Session's random numbers, so a seed gives the same Match again (ADR-0017).

local Cpu = require("src.cpu")

---@class CpuSides
---@field cpus table<integer, Cpu> by the player whose Paddle it plays
---@field private level? integer
---@field private random fun(): number
local CpuSides = {}
CpuSides.__index = CpuSides

---@class CpuSides.Options
---@field sides Session.Side[]
---@field level? integer       the CPU level, when the CPU plays a side
---@field random fun(): number the Session's

---@param options CpuSides.Options
function CpuSides.new(options)
  local cpu_sides = setmetatable({ cpus = {}, level = options.level, random = options.random }, CpuSides)
  for player, who in ipairs(options.sides) do cpu_sides:change_hands(player, who) end
  return cpu_sides
end

-- `who` plays `player`'s side from now on: a new CPU opponent if it's the CPU, else none.
---@param player integer
---@param who Session.Side
function CpuSides:change_hands(player, who)
  self.cpus[player] = who == "cpu" and Cpu.new({ level = self.level, random = self.random }) or nil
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

return CpuSides
