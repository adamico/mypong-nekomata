-- Plays the game with no one at the keys, so that `nekomata check` finds script errors in every
-- scene. The title screen waits for a key, so on its own the game would get no further:
--
--   nekomata check --frames 1500 play_through.lua
--
-- It shows the title, every page of the help and the online leaderboard, then a one-player Match at the Adaptive CPU level, then the Playground with each of
-- its controls, then a whole Match between two CPU opponents up to its end screen, the title again, and Attract
-- mode until it goes back to the title by itself. It fails if it doesn't get there. It saves nothing, so it can't change a Highscore or teach the CPU opponent you play against.

require("main")
local Adaptive = require("src.adaptive")
local Controls = require("src.controls")
local Leaderboard = require("libraries.leaderboard")
local HelpPages = require("src.help_pages")
local KINDS = require("src.pickup_kinds")
local Online = require("src.online")
local Saved = require("src.saved")
local Scenes = require("src.scenes")

Saved.store = function() end

local update_game = _update
local SPEED = 40 -- updates a frame

local PLAYER, CPU = "player", "cpu"

-- The online leaderboard as it is once an answer has come, for a player who posts, then while they pick other letters.
local function show_top_10()
  State.online = Leaderboard.new({
    player = { posting = true, letters = "NEK", id = ("0"):rep(32), refused = { "OMA" } },
    list = { entries = { { rank = 1, letters = "NEK", score = 650 } }, own = { rank = 1, score = 650 }, date = 0, rules = Online.SETTINGS.rules },
  })
end
local function pick_letters() State.leaderboard.picker = Leaderboard.new_picker("OMA") end

-- What the Playground is asked for, one every PRESS_EVERY updates.
local PRESSES, PRESS_EVERY = {
  "hitboxes", "faster", "cyan_side", "faster", "faster", "cpu_level", "serve_again", "slower", "orange_side", "cyan_side",
}, 250
for _ = -1, #KINDS do table.insert(PRESSES, 3, "pickup") end -- each kind, none, then the first to the end

local STAGES = {
  { scene = "title", updates = 60 },
  { scene = "leaderboard", updates = 60 },
  { scene = "leaderboard", updates = 80, prepare = show_top_10 },
  { scene = "leaderboard", updates = 80, prepare = pick_letters },
  { scene = "play", sides = { PLAYER, CPU }, updates = 1200 },
  { scene = "play", kind = "playground", sides = { PLAYER, CPU }, updates = (#PRESSES + 2) * PRESS_EVERY },
  { scene = "play", sides = { CPU, CPU }, until_scene = "match_end" },
  { scene = "match_end", updates = 120 },
  { scene = "title", updates = 60 },
  { scene = "attract", until_scene = "title" },
}
for page in ipairs(HelpPages) do
  table.insert(STAGES, page + 1, { scene = "help", updates = 60, prepare = function() State.help_page = page end })
end
local at, updates = 1, 0

function Controls.playground()
  return { updates % PRESS_EVERY == 0 and PRESSES[updates // PRESS_EVERY] or nil }
end

local function go_on()
  at, updates = at + 1, 0
  local stage = STAGES[at]
  if not stage then
    print("PLAYED THROUGH")
    neko.quit()
  elseif State.scene ~= stage.scene or stage.sides then
    State.setup = stage.sides and { kind = stage.kind or "match", sides = stage.sides } or State.setup
    Scenes:change(State, stage.scene)
  end
  if stage and stage.prepare then stage.prepare() end
end

function _update(dt)
  for _ = 1, SPEED do
    local stage = STAGES[at]
    if not stage then return end
    State.saved.cpu_level = Adaptive.LEVEL
    update_game(dt)
    updates = updates + 1
    if stage.until_scene then
      if State.scene == stage.until_scene then go_on() end
    elseif updates >= stage.updates then
      go_on()
    end
    if updates > 60 * 600 then error("stuck in the " .. State.scene .. " scene") end
  end
end
