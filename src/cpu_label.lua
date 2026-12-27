-- The CPU levels in words, and each CPU opponent's own, shown under its side of the Court of a Match
-- for as long as it plays. An Adaptive one shows the CPU level it plays nearest to, and its skill.

local Adaptive = require("src.adaptive")
local CpuLevels = require("src.cpu_levels")
local View = require("src.view")

local CpuLabel = {}

local LEFT, RIGHT = View.COURT.x, View.COURT.x + View.COURT.w
local TOP = View.COURT.y + View.COURT.h + View.WALL_H

-- The name of a CPU level a player can pick.
function CpuLabel.name(level)
  return level == Adaptive.LEVEL and "ADAPTIVE" or CpuLevels[level].name
end

---@param cpu Cpu
local function label_of(cpu)
  if not cpu.adaptive then return "CPU " .. CpuLabel.name(cpu.level) end
  return ("CPU ADAPTIVE: %s %.1f"):format(cpu:strength().name, cpu.adaptive.skill)
end

---@param cpu_sides CpuSides
function CpuLabel.draw(cpu_sides)
  for player, cpu in pairs(cpu_sides.cpus) do
    local label = label_of(cpu)
    local x = player == 1 and LEFT or RIGHT - neko.measure_text(label)
    gfx.text(label, x, TOP, View.PADDLE_COLOURS[player])
  end
end

return CpuLabel
