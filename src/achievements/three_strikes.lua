-- Three Strikes: winning three Rallies in a row, each with a Smash as the last Return. Any other end of a Rally starts the
-- run again, but for an Ace against the opponent, which changes nothing.

local IN_A_ROW = 3

return {
  id = "three_strikes", name = "Three Strikes", how = "Win three Rallies in a row, each with a Smash as the last Return",
  on = {
    miss = function(event, play)
      local last = play.last_returns:winning(event, play.player)
      local is_strike = last ~= nil and last.kind == "smash"
      play.match.run = is_strike and (play.match.run or 0) + 1 or 0
      return play.match.run == IN_A_ROW
    end,
    ace = function(event, play)
      if event.player == play.player then play.match.run = 0 end
    end,
  },
}
