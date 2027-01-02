-- The game's Sound effects: which there are, the versions of each, and how one is played. The
-- game and the soundboard both play them from here.
--
--   local Effects = require("sounds.effects")
--   Effects.play("plain_return", { pan = ball.x / Measures.HALF_W, speed_steps = rally.steps })

-- This folder is a project of its own, the soundboard, and a folder of the game: its files are
-- "effects" to one and "sounds.effects" to the other, so they're asked for by where this one is.
local HERE = (...):match("^(.*%.)") or ""

local Picks = require(HERE .. "picks")

local Effects = {}

---@class Effects.Kind
---@field key string        its name in code, picks.lua and the instruments' file names
---@field title string      its name on screen
---@field versions string[] each is instruments/<key>_<version>.lua
---@field by? string        the option that changes how it sounds
---@field values? number[]  the values of that option worth hearing

-- Every Sound effect, in the order the soundboard lists them.
---@type Effects.Kind[]
Effects.LIST = {
  { key = "plain_return", title = "Plain Return", versions = { "blip", "knock", "chirp" },
    by = "speed_steps", values = { 0, 1, 2, 3, 4, 6, 8, 10 } },
  { key = "smash", title = "Smash", versions = { "racket", "whip", "cannon" }, by = "wind_up", values = { 1, 2, 3 } },
  { key = "block", title = "Block", versions = { "puck", "cushion", "clunk" } },
  { key = "side_touch", title = "Side touch", versions = { "rim", "scrape", "tock" } },
  { key = "wall_bounce", title = "Wall bounce", versions = { "rail", "board", "ping" } },
  { key = "twist", title = "Twist", versions = { "strings", "grip", "ratchet" }, by = "wind_up", values = { 1, 2, 3 } },
  { key = "swing", title = "Swing", versions = { "whoosh", "swish", "zip" } },
  { key = "stagger", title = "Stagger", versions = { "rattle", "buzz", "dizzy" } },
  { key = "serve", title = "Serve", versions = { "launch", "toss" } },
  { key = "miss", title = "Miss", versions = { "goal", "drain", "buzzer" } },
  { key = "rally_won", title = "Rally won", versions = { "horn", "leap", "chime" } },
  { key = "ace", title = "Ace", versions = { "double", "climb", "bell" } },
  { key = "points", title = "Points", versions = { "tick", "coin" } },
  { key = "pickup_appeared", title = "Pick-up appears", versions = { "twinkle", "bloop", "sonar" } },
  { key = "pickup_collected", title = "Collected", versions = { "power", "harp", "sparkle" } },
  { key = "shield_save", title = "Shield save", versions = { "glass", "field", "spring" } },
  { key = "catch", title = "Catch", versions = { "latch", "suck", "settle" } },
  { key = "opening", title = "Opening", versions = { "beep", "pop" }, by = "arrival", values = { 1, 2, 3 } },
  { key = "match_end", title = "End of a Match", versions = { "anthem", "whistle" } },
  { key = "achievement_unlocked", title = "Achievement", versions = { "organ", "bonus", "ovation" } },
  { key = "menu_move", title = "Menu: move", versions = { "blip", "knock", "puck" } },
  { key = "menu_confirm", title = "Menu: confirm", versions = { "blip", "knock", "puck" } },
  { key = "menu_back", title = "Menu: back", versions = { "blip", "knock", "puck" } },
}

-- A Plain Return goes up a tone for each Speed step, as in the Omarchy version, for so many steps.
local SPEED_SEMITONES, MOST_SPEED_STEPS = 2, 24
-- A Smash gets deeper and louder with its wind-up, 1 to 3. A Twist's notes climb.
local SMASH_SEMITONES, SMASH_VOLUMES = { 5, 0, -5 }, { 0.6, 0.8, 1 }
local TWIST_SEMITONES = 3
-- The Serves left, the Paddles and the Ball, each a fourth above the one before.
local ARRIVAL_SEMITONES = 5

-- How each Sound effect that isn't always the same changes: semitones up, and a share of its volume.
local CHANGES = {
  plain_return = function(options)
    return math.min(options.speed_steps or 0, MOST_SPEED_STEPS) * SPEED_SEMITONES, 1
  end,
  smash = function(options)
    local wind_up = options.wind_up or 1
    return SMASH_SEMITONES[wind_up], SMASH_VOLUMES[wind_up]
  end,
  twist = function(options) return ((options.wind_up or 1) - 1) * TWIST_SEMITONES, 1 end,
  opening = function(options) return ((options.arrival or 1) - 1) * ARRIVAL_SEMITONES, 1 end,
}

---@class Effects.Options
---@field version? string     instead of the one in picks.lua
---@field pan? number         where it happens, -1 (the Court's left end) to 1 (its right end)
---@field speed_steps? number the Rally's Speed steps, for a Plain Return
---@field wind_up? integer    how far the Paddle is wound up, 1 to 3, for a Smash or a Twist
---@field arrival? integer    what arrives, for the Opening: 1 the Serves left, 2 the Paddles, 3 the Ball

-- A Sound effect as `synth.sfx` plays it: its version's instrument, with its pitch and volume changed.
---@param options? Effects.Options
function Effects.voice(key, options)
  options = options or {}
  local instrument = require(HERE .. "instruments." .. key .. "_" .. (options.version or Picks[key]))
  local semitones, share = 0, 1
  if CHANGES[key] then semitones, share = CHANGES[key](options) end
  return setmetatable({
    freq = instrument.freq * 2 ^ (semitones / 12),
    volume = instrument.volume * share,
  }, { __index = instrument })
end

-- Plays a Sound effect and returns the voice's id.
---@param options? Effects.Options
function Effects.play(key, options)
  local id = synth.sfx(Effects.voice(key, options))
  synth.set_pan(id, util.clamp(options and options.pan or 0, -1, 1))
  return id
end

return Effects
