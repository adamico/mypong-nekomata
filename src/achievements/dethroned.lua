-- Dethroned: beating the Champion. Adaptive is a CPU level of its own, so it never counts, even while it plays as a Champion.

local CpuLevels = require("src.cpu_levels")

local CHAMPION = #CpuLevels -- the strongest of the fixed ones

return {
  id = "dethroned", name = "Dethroned", how = "Beat the Champion",
  on = {
    finished = function(event, play) return event.winner == play.player and play.cpu_level == CHAMPION end,
  },
}
