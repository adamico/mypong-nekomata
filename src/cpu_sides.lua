-- The CPU opponents of a Session, one for each side the CPU plays: it asks each for its input, and
-- tells it what happened. It shares the Session's random numbers, so a seed gives the same Match again
-- (ADR-0023).
--
-- At the Adaptive CPU level they follow the `adaptive` state given, and only the CPU opponent of a
-- one-player Match learns into it. Saving it is up to the caller: `learnt` is what to save.
--
-- In Attract mode each side's is Adaptive on its own, from a random skill, and learns with nothing to
-- save. Making them draws those skills, cyan's then orange's, so make them before the Session (ADR-0023).

local Adaptive = require("src.adaptive")
local Cpu = require("src.cpu")

---@class CpuSides
---@field cpus table<integer, Cpu> by the player whose Paddle it plays
---@field private level? integer
---@field private adaptive? Adaptive  at the Adaptive CPU level
---@field private random fun(): number
---@field private learner? Cpu     the one that learns, if there is one
local CpuSides = {}
CpuSides.__index = CpuSides

---@class CpuSides.Options
---@field kind string          the Session's kind
---@field sides Session.Side[]
---@field level? integer       the CPU level, when the CPU plays a side: a fixed one, or Adaptive.LEVEL. Attract mode ignores it
---@field adaptive? Adaptive   for the Adaptive CPU level
---@field random fun(): number the Session's

---@param options CpuSides.Options
function CpuSides.new(options)
  local sides, is_adaptive = options.sides, options.level == Adaptive.LEVEL
  local cpu_sides = setmetatable({
    cpus = {}, level = options.level, adaptive = is_adaptive and options.adaptive or nil, random = options.random,
  }, CpuSides)
  if options.kind == "attract" then
    for player in ipairs(sides) do cpu_sides:seat_alone(player) end
    return cpu_sides
  end
  for player, who in ipairs(sides) do
    local learns = is_adaptive and options.kind == "match" and sides[3 - player] == "player"
    if who == "cpu" then cpu_sides:seat(player, learns) end
  end
  return cpu_sides
end

-- Those of a Session at the CPU level in `saved`, the Adaptive one as it had learnt to play.
---@param session { kind: string, sides: Session.Side[], random: fun(): number } or what it will be made of
---@param saved Saved
function CpuSides.from_saved(session, saved)
  return CpuSides.new({
    kind = session.kind, sides = session.sides, level = saved.cpu_level, adaptive = Adaptive.new(saved.adaptive),
    random = session.random,
  })
end

-- Has a new CPU opponent play `player`'s side.
---@private
function CpuSides:seat(player, learns)
  local cpu = Cpu.new({ level = self.level, adaptive = self.adaptive, learns = learns, random = self.random })
  self.cpus[player] = cpu
  if learns then self.learner = cpu end
end

-- Has a new CPU opponent of a random skill play `player`'s side, learning into a state of its own.
---@private
function CpuSides:seat_alone(player)
  self.cpus[player] = Cpu.new({ adaptive = Adaptive.at_random(self.random), learns = true, random = self.random })
end

-- `who` plays `player`'s side of the Playground from now on: a new CPU opponent, which never learns
-- there, if it's the CPU, else none.
---@param player integer
---@param who Session.Side
function CpuSides:change_hands(player, who)
  self.cpus[player] = nil
  if who == "cpu" then self:seat(player, false) end
end

-- The CPU level at which the CPU opponent on `player`'s side plays: a fixed one, or Adaptive.LEVEL. Nil where a player does.
---@param player integer
---@return integer?
function CpuSides:level_of(player)
  local cpu = self.cpus[player]
  return cpu and cpu.level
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
      balls = session.balls, me = session.paddles[player], opponent = session.paddles[3 - player],
      rally = session.rally, in_rally = session.phase == "rally", pickup = session.pickups.waiting,
    }, dt) or input
  end
  return all
end

---@class CpuSides.Change a CPU opponent that now plays nearest to another CPU level
---@field player integer
---@field level string     its new level's name
---@field steps_up boolean or it eases off

-- Tells `cpu`, which plays `player`'s side, of an event of both sides. Returns its new level's name, if that changed it.
local function tell(cpu, player, event)
  local lost = event.player == player
  if event.type == "split" then
    cpu:split(event.ball, event.second)
  elseif event.type == "lost_ball" then
    cpu:lost_ball(event.ball, lost)
  elseif event.type == "miss" or event.type == "ace" then
    return cpu:rally_over(event.ball, lost, event.type == "ace")
  end
end

-- Tells each CPU opponent what happened in the Session's last step. Returns the changes of level.
---@return CpuSides.Change[]
function CpuSides:react(events)
  local changes = {}
  for _, event in ipairs(events) do
    local touched = event.paddle and self.cpus[event.paddle.player]
    if touched then touched:touched(event) end
    for player = 1, 2 do
      local cpu = self.cpus[player]
      local level = cpu and tell(cpu, player, event)
      if level then table.insert(changes, { player = player, level = level, steps_up = event.player == player }) end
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
