-- What the tests of Achievements share: a Session played by its inputs, its events handed to the rules of Achievements.

local LIST = require("src.achievement_list")
local Library = require("libraries.achievements")
local AchievementIcons = require("src.achievement_icons")
local AchievementRules = require("src.achievement_rules")
local CpuSides = require("src.cpu_sides")
local PickupSupport = require("tests.pickup_support")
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

-- -- Returns played by their inputs, with the Ball put in front of the Paddle by hand.

local TWIST_DOWN = { dir = 1, fire = true }
local function idle() return PickupSupport.IDLE end

-- -1 on the left, 1 on the right.
function AchievementSupport.side_of(player) return player == T.CYAN and -1 or 1 end
local side_of = AchievementSupport.side_of

-- Puts `ball` here, flying straight across.
function AchievementSupport.put(ball, x, z, vx)
  ball.x, ball.z, ball.vx, ball.vz = x, z, vx, 0
end
local put = AchievementSupport.put

-- One step with `input` from `player` alone. Returns its events.
local function step_alone(game, player, input)
  local inputs = { table.unpack(PickupSupport.IDLE) }
  inputs[player] = input
  return game:step(inputs)
end

-- Keeps `ball` still, off the way, until `player`'s Paddle is upright, in the middle, and nothing is frozen.
local function wait_ready(game, ball, player)
  local paddle = game.session.paddles[player]
  repeat
    put(ball, side_of(player) * 6, 3, 0)
    step_alone(game, player, PickupSupport.IDLE[player])
  until paddle.stroke:is_upright() and game.session.hitstop <= 0
  paddle.z = 0
end

-- Where the Ball meets a turned Paddle for each kind of Return in a Swing, from its middle, and how near it is as Fire is
-- let go of: the Backward half leans away from the Net, so the Ball meets it later.
local SWINGS = { smash = { z = 1, at = 13.2 }, block = { z = -0.3, at = 12.7 } }

-- Has `player` return `ball` with a Return of this `kind`, or touch it with their Paddle's side.
---@param kind "plain"|"smash"|"block"|"side"
function Game:play_return(ball, player, kind)
  local side, swing = side_of(player), SWINGS[kind]
  wait_ready(self, ball, player)
  if kind == "side" then
    put(ball, side * 14.79, 0, -side * 0.1)
  else
    put(ball, side * 11.5, swing and swing.z or 0, side * 7.5)
  end
  for _ = 1, 60 do
    local twists = swing and math.abs(ball.x) < swing.at
    for _, event in ipairs(step_alone(self, player, twists and TWIST_DOWN or PickupSupport.IDLE[player])) do
      if event.ball == ball and (event.type == "return" or event.type == "side_touch") then
        return T.equal(event.kind or "side", kind)
      end
    end
  end
  error("no Return", 2)
end

-- Has `player` catch `ball`, then let go of it after a Twist, off the half of their Paddle that the Ball is on: 1 from its
-- middle for a Smash, -1 for a Block. With no Twist it's a Plain Return. Returns the event.
function Game:catch_and_let_go(ball, player, z, twists)
  wait_ready(self, ball, player)
  PickupSupport.give(self.session, player, "magnet")
  put(ball, side_of(player) * 13, z, side_of(player) * 7.5)
  self:until_event("catch", idle)
  if twists then
    for _ = 1, 25 do step_alone(self, player, TWIST_DOWN) end
  end
  return self:until_event("return", idle)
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
