-- The help's pages, in order, each a file in src/help/: a `title`, then its lines, up to about nine:
--
--   { heading = "One player" }
--   { keys = { { "W", "S" }, "or", { "up", "down" } }, words = "Move" }   -- keys as in src/prompt.lua
--   { words = "Words alone" }
--   { picture = function(y, time) ... end, height = 80 }                  -- drawn from `y` down
--
-- Only controls that exist belong here. A new device or kind of play gets a page of its own.

return {
  require("src.help.players"),

  require("src.help.strokes"),

  require("src.help.points"),

  require("src.help.playground"),

  require("src.help.menus"),
}
