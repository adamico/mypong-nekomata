-- The help's page on the title's menu and its keys.

local Adaptive = require("src.adaptive")
local CpuLabel = require("src.cpu_label")

return {
  title = "TITLE",
  { heading = "Through its menu" },
  { keys = { { "up", "down" }, "or", { "W", "S" } }, words = "Move" },
  { keys = { { "Space" } }, words = "Choose" },
  { keys = { { "left", "right" } }, words = "Change a setting" },
  { heading = "Or straight to it" },
  { keys = { { "1" }, { "2" }, "or", { "3" } }, words = "One player, two, or the Playground" },
  { keys = { { "D" } }, words = "CPU level, " .. CpuLabel.name(1) .. " to " .. CpuLabel.name(Adaptive.LEVEL) },
  { words = CpuLabel.name(Adaptive.LEVEL) .. " steps up as it Misses, eases off as you do" },
  { keys = { { "0" } }, words = "Who has the mouse" },
  { keys = { { "L" }, { "A" }, "or", { "H" } }, words = "Top 10, Achievements, or this help" },
}
