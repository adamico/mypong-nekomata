-- Spotless: winning a Match with no Ball past the player, be it a Miss, an Ace or a Lost Ball.

local function spoil(event, play)
  if event.player == play.player then play.match.is_spoilt = true end
end

return {
  id = "spotless", name = "Spotless", how = "Win a Match without letting a Ball past you",
  on = {
    miss = spoil, ace = spoil, lost_ball = spoil,
    finished = function(event, play)
      return event.winner == play.player and play.saw_whole_match and not play.match.is_spoilt
    end,
  },
}
