-- Regular: the player's own Returns, over all their Matches.

local Text = require("src.text")

local RETURNS = 1000

return {
  id = "regular", name = "Regular", how = ("Make %s Returns"):format(Text.with_commas(RETURNS)), goal = RETURNS,
  on = {
    ["return"] = function(event, play) return event.paddle.player == play.player end,
    side_touch = function(event, play) return event.first and event.paddle.player == play.player end,
  },
}
