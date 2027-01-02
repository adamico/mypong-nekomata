-- Game and Match: winning a Match.

return {
  id = "game_and_match", name = "Game and Match", how = "Win a Match",
  on = {
    finished = function(event, play) return event.winner == play.player end,
  },
}
