-- The help's page on what each player presses, as src/controls.lua reads it.

local Colours = require("src.colours")

return {
  title = "CONTROLS",
  { heading = "One player" },
  { keys = { { "W", "S" }, "or", { "up", "down" } }, words = "Move your Paddle" },
  { keys = { { "Space" }, "or", { "Shift" } }, words = "Fire: hold to Twist, let go to Swing" },
  { heading = "Two players: cyan", colour = Colours.CYAN },
  { keys = { { "W", "S" } }, words = "Move" },
  { keys = { { "Space" } }, words = "Fire" },
  { heading = "Two players: orange", colour = Colours.ORANGE },
  { keys = { { "up", "down" } }, words = "Move" },
  { keys = { { "Right Shift" } }, words = "Fire" },
}
