-- The Pick-ups of a Session (ADR-0023): which one waits on the Net and where, when the next one is due, and which each
-- player has. What each kind does is in src/pickup_kinds.lua.
--
-- Its events, by `type`:
--   pickup_appeared   of a `kind`, on the Net at `z`
--   pickup_collected  that one, by `player`, with `ball`

local JsMath = require("src.js_math")
local KINDS = require("src.pickup_kinds")
local Measures = require("src.measures")

local clamp, hypot = JsMath.clamp, JsMath.hypot

local BY_KEY = {}
for _, kind in ipairs(KINDS) do BY_KEY[kind.key] = kind end

---@class Pickups
---@field waiting? { kind: string, z: number } the one on the Net
---@field private appear boolean  they appear by themselves
---@field private random fun(): number
---@field private due integer     the Rally length at which the next one appears
---@field private last? string    the kind of the last one that appeared
---@field private active table<string, boolean>[] what each player has, by kind
local Pickups = {}
Pickups.__index = Pickups

Pickups.R = 1.2 -- its radius, in Court units
Pickups.EVERY = 6 -- Returns

local HIGHEST = Measures.HALF_H - Pickups.R -- how far up or down the Net one still lies wholly inside the Court

-- With `appear`, one appears after every EVERY Returns. `random` is theirs alone, never the Session's (ADR-0023).
---@param options { appear: boolean, random: fun(): number }
function Pickups.new(options)
  return setmetatable({
    appear = options.appear, random = options.random, due = Pickups.EVERY, active = { {}, {} },
  }, Pickups)
end

-- Whether `player` has a Pick-up of this kind.
---@param player integer
---@param key string
function Pickups:has(player, key)
  return self.active[player][key] == true
end

-- Takes the one of this kind away from `player`, if they have it: it's used up, or the Rally ended.
---@param session Session
function Pickups:use(session, player, key)
  if not self:has(player, key) then return end
  self.active[player][key] = nil
  local stop = BY_KEY[key].stop
  if stop then stop(session, player) end
end

-- Puts one of this kind on the Net, at a random height.
function Pickups:place(key, events)
  local z = (self.random() * 2 - 1) * HIGHEST
  self.waiting, self.last = { kind = key, z = z }, key
  table.insert(events, { type = "pickup_appeared", kind = key, z = z })
end

-- Any kind but the last one that appeared, as soon as there are two.
local function choose(pickups)
  local others = {}
  for _, kind in ipairs(KINDS) do
    if kind.key ~= pickups.last or #KINDS == 1 then table.insert(others, kind.key) end
  end
  return others[math.floor(pickups.random() * #others) + 1]
end

-- Whether `ball`'s last step took it through the one waiting: at speed it goes further in a step than the Ball is wide.
local function flew_through(ball, waiting)
  local x, z = ball.prev_x, ball.prev_z - waiting.z
  local dx, dz = ball.x - ball.prev_x, ball.z - ball.prev_z
  local length = dx * dx + dz * dz
  local t = length > 0 and clamp(-(x * dx + z * dz) / length, 0, 1) or 0
  return hypot(x + dx * t, z + dz * t) <= Pickups.R + Measures.BALL_R
end

local function collect(pickups, session, ball, events)
  local player, kind = ball.returned_by, BY_KEY[pickups.waiting.kind]
  table.insert(events, { type = "pickup_collected", kind = kind.key, player = player, ball = ball, z = pickups.waiting.z })
  pickups.waiting, pickups.due = nil, session.rally.length + Pickups.EVERY
  if pickups:has(player, kind.key) then return end
  if not kind.instant then pickups.active[player][kind.key] = true end
  if kind.start then kind.start(session, player, ball, events) end
end

-- After the Balls of a Rally have moved: one may be collected, by the last player to return the Ball, or appear.
---@param session Session
function Pickups:step(session, events)
  if self.waiting then
    for _, ball in ipairs(session.balls) do
      if ball.returned_by and flew_through(ball, self.waiting) then return collect(self, session, ball, events) end
    end
  elseif self.appear and session.rally.length >= self.due then
    self:place(choose(self), events)
  end
end

-- The Rally is over: none waits, and no one has any.
---@param session Session
function Pickups:end_rally(session)
  self.waiting, self.due = nil, Pickups.EVERY
  for player in ipairs(self.active) do
    for _, kind in ipairs(KINDS) do self:use(session, player, kind.key) end
  end
end

return Pickups
