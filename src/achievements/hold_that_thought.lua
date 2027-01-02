-- Hold That Thought: letting go of a Catch with a Smash.

return {
  id = "hold_that_thought", name = "Hold That Thought", how = "Let go of a Catch with a Smash",
  on = {
    -- The Return of a Ball let go of comes right after.
    let_go = function(event, play) play.rally.let_go = event.ball end,
    ["return"] = function(event, play)
      local was_held = play.rally.let_go == event.ball
      play.rally.let_go = nil
      return was_held and event.kind == "smash" and event.paddle.player == play.player
    end,
  },
}
