-- The Adaptive CPU level: how well one CPU opponent plays now, and what it has learnt of its
-- opponent. It steps up when it Misses, further when it's Aced, eases off when its opponent does, and leans
-- towards the Shots, and the side of its opponent, that have made them Miss.
--
-- It saves nothing: `kept` is what to keep between visits, and `Adaptive.new` takes it back.

local CpuLevels = require("src.cpu_levels")
local JsMath = require("src.js_math")

local clamp = JsMath.clamp

-- In the order they're added up in, which its last digits depend on (ADR-0023).
local SHOTS = { "plain", "smash", "place", "ricochet" }
local SIDES = { "up", "down" } -- the Ball sent above the opponent's Paddle, or below it
local TOP_SKILL = #CpuLevels - 1
local FIRST_SKILL = 1 -- Club
local STEP, ACE_WEIGHT = 0.25, 1.5

---@class Adaptive.Count how often it sent the Ball that way, and how often its opponent then let it past
---@field tries number
---@field misses number

---@class Adaptive.Book
---@field shot table<string, Adaptive.Count>
---@field side table<"up"|"down", Adaptive.Count>

---@class Adaptive.Kept
---@field skill number
---@field book Adaptive.Book

---@class Adaptive.Sent a Shot it played
---@field shot string
---@field side integer
---@field worked? boolean it has counted as one that worked: once, even if it made the Ball two

---@class Adaptive
---@field skill number from 0, the weakest CPU level, to 3, the strongest, and anywhere between
---@field private book Adaptive.Book
---@field private last table<Ball, Adaptive.Sent> the Shot its opponent has yet to answer, for each Ball
local Adaptive = {}
Adaptive.__index = Adaptive

-- Its place among the CPU levels a player picks from: after the fixed ones.
Adaptive.LEVEL = #CpuLevels + 1

local function finite(value)
  return type(value) == "number" and value > -math.huge and value < math.huge
end

local function field(value, name)
  return type(value) == "table" and value[name] or nil
end

-- A copy of the counts that `raw` has for each of `keys`, and zeros for any that's missing or damaged.
local function counts_from(raw, keys)
  local counts = {}
  for _, key in ipairs(keys) do
    local count = field(raw, key)
    local tries, misses = field(count, "tries"), field(count, "misses")
    local sound = finite(tries) and finite(misses) and tries >= 0 and misses >= 0
    counts[key] = { tries = sound and tries or 0, misses = sound and misses or 0 }
  end
  return counts
end

local function book_from(raw)
  return { shot = counts_from(field(raw, "shot"), SHOTS), side = counts_from(field(raw, "side"), SIDES) }
end

-- One that starts from what another `kept`. Whatever is damaged there starts afresh, on its own.
---@param kept? Adaptive.Kept
function Adaptive.new(kept)
  local skill = field(kept, "skill")
  return setmetatable({
    skill = clamp(finite(skill) and skill or FIRST_SKILL, 0, TOP_SKILL), book = book_from(field(kept, "book")),
    last = {},
  }, Adaptive)
end

-- One of a random skill, with nothing learnt.
---@param random fun(): number
function Adaptive.at_random(random)
  return Adaptive.new({ skill = random() * TOP_SKILL })
end

-- A copy of its skill and its book.
---@return Adaptive.Kept
function Adaptive:kept()
  return { skill = self.skill, book = book_from(self.book) }
end

-- How it plays now: a blend of the two fixed CPU levels either side of its skill, under the nearer one's name.
---@return CpuLevel
function Adaptive:strength()
  local below = math.min(TOP_SKILL - 1, math.floor(self.skill))
  local part, from, to = self.skill - below, CpuLevels[below + 1], CpuLevels[below + 2]
  local strength = {}
  for name, value in pairs(from) do
    strength[name] = type(value) == "number" and value + (to[name] - value) * part or value
  end
  strength.name = CpuLevels[math.floor(self.skill + 0.5) + 1].name
  return strength
end

local function side_key(side)
  return side < 0 and "up" or "down"
end

-- It played `shot`, sending `ball` to `side` of its opponent: -1 above them, 1 below.
function Adaptive:sent(ball, shot, side)
  for _, count in ipairs({ self.book.shot[shot], self.book.side[side_key(side)] }) do count.tries = count.tries + 1 end
  self.last[ball] = { shot = shot, side = side }
end

-- Its Paddle met `ball` with no Shot of its, so that it hasn't played the last one on it any more.
function Adaptive:forget(ball)
  self.last[ball] = nil
end

-- A Split made `ball` two: its last Shot sent both.
function Adaptive:split(ball, second)
  self.last[second] = self.last[ball]
end

-- Its last Shot on `ball` worked: its opponent let it past.
local function count_worked(adaptive, ball)
  local last = adaptive.last[ball]
  if not last or last.worked then return end
  for _, count in ipairs({ adaptive.book.shot[last.shot], adaptive.book.side[side_key(last.side)] }) do
    count.misses = count.misses + 1
  end
  last.worked = true
end

-- `ball` was a Lost Ball, past it if it `lost`. The Rally goes on, so its skill stays as it is.
function Adaptive:lost_ball(ball, lost)
  if not lost then count_worked(self, ball) end
  self.last[ball] = nil
end

-- The Rally ended as `ball` went past it if it `lost`, by an Ace if `ace`. Its last Shot worked if its opponent Missed it.
function Adaptive:rally_ended(ball, lost, ace)
  if not lost and not ace then count_worked(self, ball) end
  self.last = {}
  self.skill = clamp(self.skill + (lost and 1 or -1) * STEP * (ace and ACE_WEIGHT or 1), 0, TOP_SKILL)
end

-- The opponent's Misses a try, with a few tries' worth of doubt.
local function rate(count)
  return (count.misses + 1) / (count.tries + 4)
end

-- What to multiply a Shot's chance by, for how it has worked against the others: 0.5 to 2, and 1 for no lean.
function Adaptive:shot_lean(shot)
  local sum = 0
  for _, key in ipairs(SHOTS) do sum = sum + rate(self.book.shot[key]) end
  return clamp(rate(self.book.shot[shot]) / (sum / #SHOTS), 0.5, 2)
end

-- What sending the Ball to `side` of the opponent is worth: more on the side they Miss more, less on the other.
function Adaptive:side_lean(side)
  local up, down = rate(self.book.side.up), rate(self.book.side.down)
  return (side < 0 and up - down or down - up) * 0.6
end

return Adaptive
