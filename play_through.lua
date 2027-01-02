-- Plays the game with no one at the keys, so that `nekomata check` finds script errors in every
-- scene. The title screen waits for a key, so on its own the game would get no further:
--
--   nekomata check --frames 1500 play_through.lua
--
-- It shows the title, every page of the help, the online leaderboard and the Achievements, then a one-player Match at the Adaptive CPU
-- level, with the pop-up of an Achievement, then the Playground with each of its controls and each kind of Pick-up collected, then a short Match between two
-- CPU opponents up to its end screen, the title again, and Attract mode until it goes back to the title by itself. It
-- fails if it doesn't get there. It saves nothing, so it can't change a Highscore or teach the CPU opponent you play against.

require("main")
local AchievementPopup = require("src.achievement_popup")
local Achievements = require("libraries.achievements")
local Adaptive = require("src.adaptive")
local Controls = require("src.controls")
local Leaderboard = require("libraries.leaderboard")
local HelpPages = require("src.help_pages")
local KINDS = require("src.pickup_kinds")
local Online = require("src.online")
local Saved = require("src.saved")
local Scenes = require("src.scenes")
local Session = require("src.session")

Saved.store = function() end

local update_game = _update
local SPEED = 40 -- updates a frame
local MOST_FRAMES = 1450 -- below the --frames given, as running out of those is no failure

local PLAYER, CPU = "player", "cpu"

-- The online leaderboard as it is once an answer has come, for a player who posts, then while they pick other letters.
local function show_top_10()
  State.online = Leaderboard.new({
    player = { posting = true, letters = "NEK", id = ("0"):rep(32), refused = { "OMA" } },
    list = { entries = { { rank = 1, letters = "NEK", score = 650 } }, own = { rank = 1, score = 650 }, date = 0, rules = Online.SETTINGS.rules },
  })
end
local function pick_letters() State.leaderboard.picker = Leaderboard.new_picker("OMA") end

local function unlock_one() Achievements.unlock(State.achievements, "game_and_match") end

-- What the Playground is asked for, one every PRESS_EVERY updates.
local PRESSES, PRESS_EVERY = {
  "cyan_side", "hitboxes", "faster", "faster", "cpu_level", "serve_again", "slower", "orange_side", "cyan_side",
}, 100
for _ = -1, #KINDS do table.insert(PRESSES, 5, "pickup") end -- each kind, none, then the first to the end

-- A Match's Serves left as it starts here, not all nine: two strong CPU opponents can play on for ten minutes.
local SERVES = 2

local STAGES = {
  { scene = "title", updates = 60 },
  { scene = "leaderboard", updates = 60 },
  { scene = "leaderboard", updates = 80, prepare = show_top_10 },
  { scene = "leaderboard", updates = 80, prepare = pick_letters },
  { scene = "achievements", updates = 60 },
  { scene = "achievements", updates = 60, prepare = unlock_one },
  { scene = "play", sides = { PLAYER, CPU }, updates = 1200, tells = true },
  { scene = "play", kind = "playground", sides = { PLAYER, CPU }, updates = (#PRESSES + 2) * PRESS_EVERY },
  { scene = "play", sides = { CPU, CPU }, serves = SERVES, until_scene = "match_end" },
  { scene = "match_end", updates = 120 },
  { scene = "title", updates = 60 },
  { scene = "attract", serves = SERVES, until_scene = "title" },
}
for page in ipairs(HelpPages) do
  table.insert(STAGES, page + 1, { scene = "help", updates = 60, prepare = function() State.help_page = page end })
end
local at, updates, frames = 1, 0, 0
local told = false -- whether a pop-up has shown
local collected = {} -- the kinds of Pick-up collected in the Playground, by key

function Controls.playground()
  return { updates % PRESS_EVERY == 0 and PRESSES[updates // PRESS_EVERY] or nil }
end

local step = Session.step
function Session:step(...)
  local events = step(self, ...)
  for _, event in ipairs(events) do
    if self.kind == "playground" and event.type == "pickup_collected" then collected[event.kind] = true end
  end
  return events
end

-- Whether the Playground's next press has to wait: the CPU opponents haven't collected the kind chosen yet. It's put in
-- the Ball's way, or that could take long.
local function pickup_waits()
  if STAGES[at].kind ~= "playground" then return false end
  local session = State.session
  local pickups = session.pickups
  if not pickups.chosen or collected[pickups.chosen] then return false end
  if pickups.waiting then pickups.waiting.z = util.clamp(session.balls[1].z, -7, 7) end
  return true
end

local function check_playground()
  assert(State.session.kind == "playground", "never reached the Playground")
  for _, kind in ipairs(KINDS) do assert(collected[kind.key], "the Playground's " .. kind.name .. " was never collected") end
end

local function go_on()
  assert(not STAGES[at].tells or told, "no pop-up said that an Achievement was unlocked")
  if STAGES[at].kind == "playground" then check_playground() end
  at, updates = at + 1, 0
  local stage = STAGES[at]
  if not stage then
    print("PLAYED THROUGH")
    neko.quit()
  elseif State.scene ~= stage.scene or stage.sides then
    if State.scene == stage.scene then Scenes:change(State, "title") end -- or the scene would just go on
    State.setup = stage.sides and { kind = stage.kind or "match", sides = stage.sides } or State.setup
    Scenes:change(State, stage.scene)
  end
  if stage and stage.serves then State.session.match.serves_left = stage.serves end
  if stage and stage.prepare then stage.prepare() end
end

function _update(dt)
  frames = frames + 1
  if frames > MOST_FRAMES then error("stuck in the " .. State.scene .. " scene") end
  for _ = 1, SPEED do
    local stage = STAGES[at]
    if not stage then return end
    State.saved.cpu_level = Adaptive.LEVEL
    local waits = pickup_waits()
    update_game(dt)
    told = told or AchievementPopup.showing(State) ~= nil
    if not waits then updates = updates + 1 end
    if stage.until_scene then
      if State.scene == stage.until_scene then go_on() end
    elseif updates >= stage.updates then
      go_on()
    end
  end
end
