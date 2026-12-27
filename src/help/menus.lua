-- The help's page on the keys around a Match.

local Adaptive = require("src.adaptive")
local CpuLabel = require("src.cpu_label")

return {
  title = "MENUS",
  { heading = "On the title" },
  { keys = { { "1" }, "or", { "2" } }, words = "Start with one player, or two" },
  { keys = { { "D" } }, words = "CPU level, " .. CpuLabel.name(1) .. " to " .. CpuLabel.name(Adaptive.LEVEL) },
  { words = CpuLabel.name(Adaptive.LEVEL) .. " steps up as it Misses, eases off as you do" },
  { keys = { { "H" } }, words = "This help" },
  { heading = "In a Match" },
  { keys = { { "Enter" }, { "Esc" }, "or", { "P" } }, words = "Pause: volumes, back to title" },
  { keys = { { "Shift" }, "+", { "M" } }, words = "Sound on or off, anywhere" },
  { heading = "When it's over" },
  { keys = { { "Space" }, "or", { "X" } }, words = "Play again, or back to title" },
}
