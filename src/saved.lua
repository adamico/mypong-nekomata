-- What's kept from one visit to the next, in one table: `State.saved`. An entry that's missing or
-- damaged falls back to its default, and the rest is kept. To keep something more, add it to ENTRIES.

local Adaptive = require("src.adaptive")
local Identity = require("src.identity")

---@class Saved
---@field highscore integer 0 until there is one
---@field cpu_level integer in src/cpu_levels.lua, or Adaptive.LEVEL
---@field adaptive Adaptive.Kept what the Adaptive CPU level has learnt
---@field mouse_player integer who has the mouse, 0 for no one
---@field identity Identity    who the player is on the online leaderboard
---@field unposted Saved.Unposted the best Points of a one-player Match that the online leaderboard hasn't taken

---@class Saved.Unposted
---@field points integer 0 for none
---@field seconds integer how long their Match took

local Saved = {}

local function whole_number(value, lowest, highest)
  local whole = type(value) == "number" and math.tointeger(value)
  return whole and whole >= lowest and whole <= highest and whole or nil
end

---@return Saved.Unposted
function Saved.nothing_unposted()
  return { points = 0, seconds = 0 }
end

local function read_unposted(value)
  local found = type(value) == "table" and value or {}
  local points, seconds = whole_number(found.points, 1, math.maxinteger), whole_number(found.seconds, 0, math.maxinteger)
  return points and seconds and { points = points, seconds = seconds } or Saved.nothing_unposted()
end

-- Each entry's default, and `read`, which returns the value saved, or nil if it's damaged.
local ENTRIES = {
  highscore = { default = 0, read = function(value) return whole_number(value, 0, math.maxinteger) end },
  cpu_level = { default = 2, read = function(value) return whole_number(value, 1, Adaptive.LEVEL) end }, -- Club
  adaptive = { read = function(value) return Adaptive.new(value):kept() end }, -- piece by piece, with its own defaults
  mouse_player = { default = 0, read = function(value) return whole_number(value, 0, 2) end },
  identity = { read = Identity.from },
  unposted = { read = read_unposted },
}

-- The entries of `raw`, whatever it is.
---@return Saved
function Saved.from(raw)
  local saved, found = {}, type(raw) == "table" and raw or {}
  for name, entry in pairs(ENTRIES) do
    local value = entry.read(found[name])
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
