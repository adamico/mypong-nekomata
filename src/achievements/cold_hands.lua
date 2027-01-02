-- Cold Hands: winning a Match without a Smash of the player's. A Catch let go of as a Smash is one: it has its `return` too.

return {
  id = "cold_hands", name = "Cold Hands", how = "Win a Match without making a Smash",
  on = {
    ["return"] = function(event, play)
      if event.kind == "smash" and event.paddle.player == play.player then play.match.has_smashed = true end
    end,
    finished = function(event, play)
      return event.winner == play.player and play.saw_whole_match and not play.match.has_smashed
    end,
  },
}
