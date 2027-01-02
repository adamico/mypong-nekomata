-- Attract mode's rules: two CPU opponents that adapt, and a whole Match between them. Its scene is in
-- tests/attract_scene.lua.

local CpuSides = require("src.cpu_sides")
local Random = require("src.random")
local Session = require("src.session")
local T = require("tests.support")

local DT = T.DT
local BOTH_CPU = { "cpu", "cpu" }
local LONGEST = 1200 -- seconds: a Match is over well before this

local tests = {}

-- Attract mode on a seed: its CPU opponents, made before its Session as in the Omarchy version, and the Session.
local function attract(seed)
  local random = Random.new(seed)
  local cpu_sides = CpuSides.new({ kind = "attract", sides = BOTH_CPU, level = 2, random = random })
  return cpu_sides, Session.new({ kind = "attract", sides = BOTH_CPU, random = random, pickup_random = Random.new(1) })
end

local function skills(cpu_sides)
  return cpu_sides.cpus[T.CYAN].adaptive.skill, cpu_sides.cpus[T.ORANGE].adaptive.skill
end

-- Plays it to its end. Returns its last event, how many of each type there were, and how often each side's
-- skill changed.
local function play_out(cpu_sides, session)
  local last, counts, changes, before = nil, {}, { 0, 0 }, { skills(cpu_sides) }
  local idle = { { dir = 0, fire = false }, { dir = 0, fire = false } }
  for _ = 1, LONGEST / DT do
    if session.finished then break end
    local events = session:step(cpu_sides:inputs(session, idle, DT), DT)
    cpu_sides:react(events)
    for _, event in ipairs(events) do last, counts[event.type] = event, (counts[event.type] or 0) + 1 end
    for player, skill in ipairs({ skills(cpu_sides) }) do
      if skill ~= before[player] then before[player], changes[player] = skill, changes[player] + 1 end
    end
  end
  return last, counts, changes
end

tests["both CPU opponents start from a random skill of their own, whatever CPU level the player chose"] = function()
  local lowest, highest = 3, 0
  for seed = 1, 20 do
    local cyan, orange = skills((attract(seed)))
    T.ok(cyan ~= orange, "the same skill on both sides, seed " .. seed)
    lowest, highest = math.min(lowest, cyan, orange), math.max(highest, cyan, orange)
  end
  T.ok(lowest >= 0 and lowest < 0.5, "the lowest was " .. lowest)
  T.ok(highest <= 3 and highest > 2.5, "the highest was " .. highest)
end

tests["a whole Match plays to its end, both sides adapting, with nothing for the Highscore or to keep"] = function()
  local cpu_sides, session = attract(1)
  local finished, counts, changes = play_out(cpu_sides, session)
  T.equal(finished and finished.type, "finished")
  T.ok(finished.points[finished.winner] > finished.points[3 - finished.winner], "the winner has more Points")
  T.ok(counts.miss >= 9, "every Serve was used up")
  T.equal(finished.highscore, nil, "Points for the Highscore")
  T.ok(changes[T.CYAN] > 0 and changes[T.ORANGE] > 0, "a side never adapted")
  T.equal(cpu_sides:learnt(), nil, "what to keep")
end

tests["a seed gives the same Match again"] = function()
  local first, second = play_out(attract(5)), play_out(attract(5))
  T.same_list(first.points, second.points)
end

tests["a Miss makes the side that Missed step up and the other ease off"] = function()
  local cpu_sides = attract(1)
  for _, cpu in pairs(cpu_sides.cpus) do cpu.adaptive.skill = 1.5 end
  cpu_sides:react({ { type = "miss", player = T.CYAN } })
  local cyan, orange = skills(cpu_sides)
  T.equal(cyan, 1.75, "cyan's skill")
  T.equal(orange, 1.25, "orange's skill")
end

return tests
