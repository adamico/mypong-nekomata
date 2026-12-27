-- The help's page on how a Match is won. Its numbers are the rules' own.

local Match = require("src.match")

return {
  title = "POINTS",
  { heading = "A Miss pays both players for their Returns" },
  { words = ("%d Points a Return if the other player missed"):format(Match.POINTS_PER_RETURN) },
  { words = ("%d Points a Return if you missed"):format(Match.POINTS_AFTER_OWN_MISS) },
  { heading = "An Ace is a Serve no one touched" },
  { words = ("%d Points, and the Serve is taken again"):format(Match.ACE_BONUS) },
  { heading = "Winning the Match" },
  { words = ("Each Miss uses up one of the %d Serves."):format(Match.SERVES) },
  { words = "The most Points when they run out wins." },
  { words = "Level Points bring an Extra Serve." },
}
