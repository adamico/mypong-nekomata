-- Off the Rim: winning a Rally with a Ricochet as the last Return. Any Side touch will do, as for the Adaptive CPU level.

return {
  id = "off_the_rim", name = "Off the Rim", how = "Win a Rally with a Ricochet as the last Return",
  on = {
    miss = function(event, play)
      local last = play.last_returns:winning(event, play.player)
      return last ~= nil and last.kind == "side_touch"
    end,
  },
}
