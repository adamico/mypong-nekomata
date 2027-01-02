-- Full Hands, Marathon and Regular: what a long Rally earns, and what all of them together do.

local AchievementSupport = require("tests.achievement_support")
local Ball = require("src.ball")
local T = require("tests.support")

local tests = {}

local CYAN, ORANGE = T.CYAN, T.ORANGE
local STILL = { dir = 0, fire = false }
local function idle() return { STILL, STILL } end

-- A one-player Match in its first Rally, with cyan's side the player's unless `sides` says otherwise.
local function in_rally(sides)
  local game = AchievementSupport.start({ sides = sides })
  game:until_event("served", idle)
  return game
end

-- Has `player` collect a Pick-up of this kind: the Ball they last returned flies through it.
local function collect(game, player, kind)
  local session = game.session
  session.pickups:place(kind, {})
  session.pickups.waiting.z = 0
  local ball = Ball.new({ vx = player == CYAN and 7.5 or -7.5 })
  ball.returned_by, session.balls = player, { ball }
  T.equal(game:until_event("pickup_collected", idle).player, player)
end

tests["three kinds of Pick-up collected in one Rally earn Full Hands, on either side"] = function()
  for player, sides in ipairs({ { "player", "cpu" }, { "cpu", "player" } }) do
    local game = in_rally(sides)
    collect(game, player, "long_paddle")
    collect(game, player, "magnet")
    T.equal(game:times("full_hands"), 0, "with two")
    collect(game, player, "split")
    T.equal(game:times("full_hands"), 1, "with three")
  end
end

tests["a Pick-up used up still counts for Full Hands"] = function()
  local game = in_rally()
  collect(game, CYAN, "shield")
  game.session.balls = { Ball.new({ x = -15, vx = -7.5 }) } -- past cyan's Paddle
  game:until_event("shield_save", idle)
  T.ok(not game.session.pickups:has(CYAN, "shield"))
  collect(game, CYAN, "magnet")
  collect(game, CYAN, "long_paddle")
  T.equal(game:times("full_hands"), 1)
end

tests["the same kind again, and what the CPU opponent collects, don't count for Full Hands"] = function()
  local game = in_rally()
  for _, kind in ipairs({ "magnet", "split", "split", "magnet" }) do collect(game, CYAN, kind) end
  for _, kind in ipairs({ "shield", "long_paddle", "magnet", "split" }) do collect(game, ORANGE, kind) end
  T.equal(game:times("full_hands"), 0)
end

tests["three kinds over two Rallies don't earn Full Hands"] = function()
  local game = in_rally()
  collect(game, CYAN, "magnet")
  collect(game, CYAN, "split")
  game.session.balls = { Ball.new({ x = 15, vx = 7.5 }) } -- past orange's Paddle
  game:until_event("served", idle)
  collect(game, CYAN, "shield")
  T.equal(game:times("full_hands"), 0)
end

return tests
