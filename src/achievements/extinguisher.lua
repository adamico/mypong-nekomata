-- Extinguisher: winning a Rally with a Block of a Smash as the last Return.

return {
  id = "extinguisher", name = "Extinguisher", how = "Win a Rally with a Block of a Smash as the last Return",
  on = {
    miss = function(event, play)
      local last = play.last_returns:winning(event, play.player)
      return last ~= nil and last.kind == "block" and last.of_smash
    end,
  },
}
