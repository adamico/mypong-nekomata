-- Four Figures: 1,000 Points in a Match that's finished, won or lost.

local Numbers = require("src.numbers")

local POINTS = 1000

return {
  id = "four_figures", name = "Four Figures", how = ("Make %s Points in a Match"):format(Numbers.with_commas(POINTS)),
  on = {
    finished = function(event, play) return event.points[play.player] >= POINTS end,
  },
}
