-- What's kept from one visit to the next, in one table: `State.saved`. An entry that's missing or
-- damaged falls back to its default, and the rest is kept. To keep something more, add it to ENTRIES.

local Adaptive = require("src.adaptive")
local Online = require("src.online")

---@class Saved
---@field rules integer       the rules version its Highscore was made under (ADR-0022)
---@field highscore integer 0 until there is one under these rules
---@field cpu_level integer in src/cpu_levels.lua, or Adaptive.LEVEL
---@field adaptive Adaptive.Kept what the Adaptive CPU level has learnt
---@field mouse_player integer who has the mouse, 0 for no one
---@field achievements Achievements.Kept which ones are unlocked, once src/achievement_book.lua has started from it
---@field leaderboard table    who the player is on the online leaderboard, and the best Points it has yet to take

local Saved = {}

local function whole_number(value, lowest, highest)
  local whole = type(value) == "number" and math.tointeger(value)
  return whole and whole >= lowest and whole <= highest and whole or nil
end

-- Each entry's default, and `read`, which returns the value saved, or nil if it's damaged.
-- It's given everything found too, for an entry that had another name in an earlier version.
local ENTRIES = {
  rules = { read = function() return Online.SETTINGS.rules end },
  -- One made under other rules is dropped. Up to 1.1.1, which had no Pick-ups, the rules version wasn't saved.
  highscore = { default = 0, read = function(value, found)
    return found.rules == Online.SETTINGS.rules and whole_number(value, 0, math.maxinteger) or nil
  end },
  cpu_level = { default = 2, read = function(value) return whole_number(value, 1, Adaptive.LEVEL) end }, -- Club
  adaptive = { read = function(value) return Adaptive.new(value):kept() end }, -- piece by piece, with its own defaults
  mouse_player = { default = 0, read = function(value) return whole_number(value, 0, 2) end },
  -- For good, whatever the rules version. The library drops what's damaged inside, as it unlocks what a lowered goal now gives.
  achievements = { read = function(value) return type(value) == "table" and value or {} end },
  leaderboard = { read = function(_, found) return Online.read_saved(found) end },
}

-- The entries of `raw`, whatever it is.
---@return Saved
function Saved.from(raw)
  local saved, found = {}, type(raw) == "table" and raw or {}
  for name, entry in pairs(ENTRIES) do
    local value = entry.read(found[name], found)
    if value == nil then value = entry.default end
    saved[name] = value
  end
  return saved
end

-- `neko.load` raises on a file that isn't JSON: that's as good as none.
---@return Saved
function Saved.load()
  local ok, raw = pcall(neko.load)
  return Saved.from(ok and raw)
end

-- Whether anything is saved, damaged or not.
function Saved.exists()
  local ok, raw = pcall(neko.load)
  return not ok or raw ~= nil
end

---@param saved Saved
function Saved.store(saved)
  neko.save(saved)
end

-- The CPU level `by` further on, round from Adaptive to the weakest. It's still to be stored.
---@param saved Saved
---@param by integer
function Saved.change_cpu_level(saved, by)
  saved.cpu_level = util.wrap(saved.cpu_level + by, 1, Adaptive.LEVEL + 1)
end

-- Takes a finished Match's `highscore`, nil unless it was a one-player Match. Returns whether it's a
-- new Highscore, which is still to be stored.
---@param saved Saved
---@param points integer?
function Saved.beat_highscore(saved, points)
  if not points or points <= saved.highscore then return false end
  saved.highscore = points
  return true
end

return Saved
