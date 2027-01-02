-- The help's page on the Playground and its own controls.

local Controls = require("src.controls")

return {
  title = "PLAYGROUND",
  { heading = "Practise with no Points: both ends are Walls" },
  { keys = { { "3" } }, words = "Start it from the title" },
  { heading = "While it runs" },
  { keys = { { "1" }, "or", { "2" } }, words = "Player, CPU or empty, for each side" },
  { keys = { { "D" } }, words = "CPU level" },
  { keys = { { "R" } }, words = "Serve again, at a Serve's speed" },
  { keys = { { "-", "+" } }, words = "The Rally's speed" },
  { keys = { { "U" } }, words = "Change the Pick-up on the Net" },
  { keys = { { "H" } }, words = "Show where the Ball can touch" },
  {
    keys = function(devices) return { { "X" }, "or", Controls.gamepad_prompt(devices, "title") } end,
    words = "Back to title, by key or gamepad",
  },
}
