-- The game's scenes by name: `State.scene` holds the current one's. Each has a file in
-- src/scenes/, with an `enter`, an `update` that may return the scene to go to, and a `draw`, all
-- given `State`.

return util.state_machine({
  title = require("src.scenes.title"),
  help = require("src.scenes.help"),
  play = require("src.scenes.play"),
  attract = require("src.scenes.attract"),
  match_end = require("src.scenes.match_end"),
  leaderboard = require("src.scenes.leaderboard"),
  achievements = require("src.scenes.achievements"),
}, { field = "scene" })
