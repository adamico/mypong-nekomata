-- What the tests of Achievements share: a Session played by its inputs, its events handed to the rules of Achievements.

local LIST = require("src.achievement_list")
local Library = require("libraries.achievements")
local AchievementIcons = require("src.achievement_icons")
local AchievementRules = require("src.achievement_rules")
local CpuSides = require("src.cpu_sides")
local Random = require("src.random")
local Session = require("src.session")
local T = require("tests.support")

local AchievementSupport = {}

local LONGEST_RALLY = 120 -- seconds

---@class AchievementGame
---@field session Session
---@field rules AchievementRules
---@field cpu_sides CpuSides for their CPU level alone: the inputs are the test's
---@field earned string[] the ids of what was earned so far, in order
local Game = {}
Game.__index = Game

-- A Session that starts: a one-player Match without Pick-ups, cyan the player's, unless `options` says otherwise.
-- `serves` is how many Serves are left, for a shorter Match, and `level` the CPU level, `skill` how well an Adaptive one plays.
---@param options? { kind?: Session.Kind, sides?: Session.Side[], serves?: integer, pickups?: boolean, level?: integer, skill?: number }
function AchievementSupport.start(options)
  options = options or {}
  local kind, sides = options.kind or "match", options.sides or { "player", "cpu" }
  local session = Session.new({
    kind = kind, sides = sides, random = Random.new(1),
    pickups = options.pickups or false, pickup_random = Random.new(1),
  })
  if options.serves then session.match.serves_left = options.serves end
  local cpu_sides = CpuSides.from_saved(
    { kind = kind, sides = sides, random = Random.new(1) },
    { cpu_level = options.level or 1, adaptive = { skill = options.skill } }
  )
  return setmetatable({
    session = session, cpu_sides = cpu_sides, rules = AchievementRules.new(session), earned = {},
  }, Game)
end

-- One step with these inputs. Returns its events.
---@param inputs Paddle.Input[]
function Game:step(inputs)
  local events = self.session:step(inputs, T.DT)
  for _, id in ipairs(self.rules:react(events, self.cpu_sides)) do table.insert(self.earned, id) end
  return events
end

-- How often the Achievement with this id was earned.
---@param id string
function Game:times(id)
  local count = 0
  for _, earned in ipairs(self.earned) do count = count + (earned == id and 1 or 0) end
  return count
end

-- Steps until an event of `type`, with what `inputs(session)` returns each time. Returns that event.
---@param type string
---@param inputs fun(session: Session): Paddle.Input[]
function Game:until_event(type, inputs)
  for _ = 1, LONGEST_RALLY / T.DT do
    for _, event in ipairs(self:step(inputs(self.session))) do
      if event.type == type then return event end
    end
  end
  error("no " .. type, 2)
end

-- The inputs of a Rally that `winner` wins: both go after the Ball, until the other has returned it once and keeps
-- out of its way.
---@param winner integer
function AchievementSupport.won_by(winner)
  return function(session)
    local inputs, ball = {}, session.balls[1]
    for player, paddle in ipairs(session.paddles) do
      local off = ball.z - paddle.z
      local dir = math.abs(off) > 0.3 and (off > 0 and 1 or -1) or 0
      if player ~= winner and session.rally.returns[player] > 0 then dir = ball.z > 0 and -1 or 1 end
      inputs[player] = { dir = dir, fire = false }
    end
    return inputs
  end
end

-- Plays the rest of the Match, every Rally won by `winner`.
---@param winner integer
function Game:play_match(winner)
  local finished = self:until_finished(AchievementSupport.won_by(winner))
  T.equal(finished.winner, winner, "the winner")
end

-- Plays on to the end of the Match, as `inputs(session)` says. Returns the event that ends it.
---@param inputs fun(session: Session): Paddle.Input[]
function Game:until_finished(inputs)
  while true do
    self:until_event("served", inputs)
    self:until_event("miss", inputs)
    if self.session.match.winner then return self:until_event("finished", inputs) end
  end
end

local function put_in_list(achievements)
  table.move(achievements, 1, math.max(#achievements, #LIST), 1, LIST)
  Library.setup({ list = LIST })
end

-- Runs `test` with these Achievements in place of the game's own. One without an icon gets an empty one.
---@param achievements Achievement[]
---@param test fun()
function AchievementSupport.with_list(achievements, test)
  local real = { table.unpack(LIST) }
  local added = {}
  for _, achievement in ipairs(achievements) do
    if not AchievementIcons.ICONS[achievement.id] then added[achievement.id] = function() end end
  end
  for id, icon in pairs(added) do AchievementIcons.ICONS[id] = icon end
  put_in_list(achievements)
  local ok, message = pcall(test)
  put_in_list(real)
  for id in pairs(added) do AchievementIcons.ICONS[id] = nil end
  if not ok then error(message, 0) end
end

return AchievementSupport
