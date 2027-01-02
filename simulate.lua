-- Plays Matches between CPU opponents without drawing them, for simulate.sh: run that, which also says what it found.
--
-- SIMULATE, in the environment, is "left:right:pickups:first:count": each side's CPU level (5 is the Adaptive one; 5:5 is
-- Attract mode's Match), "on" or "off", the first seed and how many Matches. With Pick-ups and without, a seed plays the same
-- until the first one appears. It prints a line for each kind of Pick-up, then one for each thing that
-- tools/simulation_report.py counts, their fields separated by spaces.

local Adaptive = require("src.adaptive")
local CpuSides = require("src.cpu_sides")
local KINDS = require("src.pickup_kinds")
local Pickups = require("src.pickups")
local Random = require("src.random")
local Session = require("src.session")

local DT = 1 / 120
local LONGEST = 1200 -- seconds, after which a Match counts as endless

local left, right, pickups, first, count = os.getenv("SIMULATE"):match("^(%d):(%d):(%a+):(%d+):(%d+)$")
local levels, seed, last = { tonumber(left), tonumber(right) }, tonumber(first), tonumber(first) + tonumber(count) - 1

local STILL = { dir = 0, fire = false }

local function say(what, ...)
  print(table.concat({ "SIM", what, left, right, pickups, seed, ... }, " "))
end

-- The CPU opponents of a Match, as a list of CpuSides: one for each side, or one for both in Attract mode.
local function seat(random)
  if levels[1] == Adaptive.LEVEL and levels[2] == Adaptive.LEVEL then
    return { CpuSides.new({ kind = "attract", sides = { "cpu", "cpu" }, random = random }) }, "attract"
  end
  local seated = {}
  for player, level in ipairs(levels) do
    local sides = { "player", "player" }
    sides[player] = "cpu"
    seated[player] = CpuSides.new({ kind = "match", sides = sides, level = level, adaptive = Adaptive.new(), random = random })
  end
  return seated, "match"
end

-- How many Points `player` is ahead by.
local function lead_of(player, session)
  local points = session.match:points()
  return points[player] - points[3 - player]
end

-- What this Rally counts, said once it's known who won it.
local function new_rally()
  return { steps = 0, collected = {}, returned = {} }
end

local function rally_over(rally, event, session)
  for _, each in ipairs(rally.collected) do
    say("collected", each.kind, each.player, each.player ~= event.player and 1 or 0, lead_of(each.player, session) - each.lead)
  end
  -- Without Pick-ups: what becomes of a player who has just made a Return, once one would have appeared.
  for player, each in pairs(rally.returned) do
    say("returned", player, each.returns, player ~= event.player and 1 or 0, lead_of(player, session) - each.lead)
  end
  say("rally", event.type, ("%.1f"):format(rally.steps * DT), session.rally.length)
end

-- Whether an event is a Return: a Side touch is one too, the first time.
local function is_return(event)
  return event.type == "return" or event.type == "side_touch" and event.first
end

local function take_in(rally, event, session)
  if event.type == "pickup_appeared" then
    say("appeared", event.kind)
  elseif event.type == "pickup_collected" then
    table.insert(rally.collected, { kind = event.kind, player = event.player, lead = lead_of(event.player, session) })
    if event.kind == "split" then rally.splitter = event.player end
  elseif is_return(event) and pickups == "off" and session.rally.length >= Pickups.EVERY then
    local player = event.paddle.player
    local each = rally.returned[player] or { returns = 0, lead = lead_of(player, session) }
    each.returns, rally.returned[player] = each.returns + 1, each
  elseif event.type == "shield_save" then
    say("shield_save", event.player)
  elseif event.type == "catch" then
    say("catch", event.paddle.player)
  elseif event.type == "lost_ball" then
    say("lost_ball", event.player == rally.splitter and "collector" or "opponent")
  elseif event.type == "miss" or event.type == "ace" then
    rally_over(rally, event, session)
  end
end

-- What the report calls each kind of Pick-up, in their order.
local function name_kinds()
  for _, kind in ipairs(KINDS) do say("kind", kind.key, kind.name) end
end

local function play_match()
  local random = Random.new(seed)
  local cpus, kind = seat(random)
  local options = { kind = kind, sides = { "cpu", "cpu" }, random = random, pickup_random = Random.new(seed + 100000) }
  if pickups == "off" then options.pickups = false end
  local session = Session.new(options)
  local steps, rally = 0, new_rally()
  while not session.finished and steps < LONGEST / DT do
    local inputs = { STILL, STILL }
    for _, sides in ipairs(cpus) do inputs = sides:inputs(session, inputs, DT) end
    local events = session:step(inputs, DT)
    for _, sides in ipairs(cpus) do sides:react(events) end
    if session.phase == "rally" then rally.steps = rally.steps + 1 end
    for _, event in ipairs(events) do take_in(rally, event, session) end
    if session.phase == "serve" then rally = new_rally() end
    steps = steps + 1
  end
  local points = session.match:points()
  say("match", session.match.winner or 0, ("%.1f"):format(steps * DT), points[1], points[2])
end

name_kinds()

-- One Match a frame, as the engine stops a frame that takes ten seconds.
function _update()
  play_match()
  seed = seed + 1
  if seed > last then neko.quit() end
end
