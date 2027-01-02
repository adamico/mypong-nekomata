-- The CPU opponents of a Session: whose input they give, and when the Adaptive CPU level learns.

local Adaptive = require("src.adaptive")
local Ball = require("src.ball")
local CpuSides = require("src.cpu_sides")
local PickupSupport = require("tests.pickup_support")
local Random = require("src.random")
local Session = require("src.session")
local T = require("tests.support")

local DT = T.DT
local CHAMPION = 4

local tests = {}

-- A Session with the CPU on both sides, and its CpuSides.
local function cpu_match(level, seed)
  local sides, random = { "cpu", "cpu" }, Random.new(seed)
  return Session.new({ kind = "match", sides = sides, random = random }),
    CpuSides.new({ kind = "match", sides = sides, level = level, random = random })
end

local NOTHING = { { dir = 0, fire = false }, { dir = 0, fire = false } }

tests["it draws no random numbers while a Smash freezes play"] = function()
  local session, cpu_sides = cpu_match(CHAMPION, 1)
  local frozen = 0
  for _ = 1, 60 / DT do
    local inputs = cpu_sides:inputs(session, NOTHING, DT)
    if session.hitstop > 0 then
      frozen = frozen + 1
      T.equal(inputs, NOTHING, "the inputs in a hitstop")
    end
    session:step(inputs, DT)
  end
  T.ok(frozen > 0, "no Smash")
end

tests["a player's own side keeps their input"] = function()
  local sides, random = { "player", "cpu" }, Random.new(1)
  local session = Session.new({ kind = "match", sides = sides, random = random })
  local cpu_sides = CpuSides.new({ kind = "match", sides = sides, level = 1, random = random })
  local mine = { dir = -1, fire = true }
  local inputs = cpu_sides:inputs(session, { mine, NOTHING[2] }, DT)
  T.equal(inputs[T.CYAN], mine)
  T.ok(inputs[T.ORANGE] ~= NOTHING[2], "orange's comes from the CPU opponent")
end

-- A Session of a kind at the Adaptive CPU level, with the CPU opponents of its sides.
local function adaptive_session(kind, sides, seed)
  local random, adaptive = Random.new(seed), Adaptive.new()
  local session = Session.new({ kind = "match", sides = sides, random = random })
  return session, CpuSides.new({ kind = kind, sides = sides, level = Adaptive.LEVEL, adaptive = adaptive, random = random })
end

-- Plays it for so many seconds, with a player who stands still. Returns the news of CPU levels.
local function play_on(session, cpu_sides, seconds)
  local news = {}
  for _ = 1, seconds / DT do
    local events = session:step(cpu_sides:inputs(session, NOTHING, DT), DT)
    for _, change in ipairs(cpu_sides:react(events)) do table.insert(news, change) end
  end
  return news
end

tests["in a one-player Match the Adaptive level eases off as the player Misses, and tells of each new level"] = function()
  local session, cpu_sides = adaptive_session("match", { "player", "cpu" }, 1)
  local news = play_on(session, cpu_sides, 60)
  T.equal(#news, 1)
  T.equal(news[1].level, "ROOKIE")
  T.equal(news[1].player, T.ORANGE)
  T.equal(news[1].steps_up, false)
  local learnt = cpu_sides:learnt()
  T.ok(learnt and learnt.skill < 1, "it hasn't eased off")
  T.ok(learnt and learnt.book.side.up.tries + learnt.book.side.down.tries > 0, "it has counted no Shot")
end

tests["it steps up when it's the one who Misses, whichever side it plays"] = function()
  for player, sides in ipairs({ { "cpu", "player" }, { "player", "cpu" } }) do
    local _, cpu_sides = adaptive_session("match", sides, 1)
    local miss, all = { type = "miss", player = player }, {}
    for _ = 1, 3 do
      for _, change in ipairs(cpu_sides:react({ miss })) do table.insert(all, change) end
    end
    T.equal(#all, 1)
    T.equal(all[1].level, "PRO")
    T.equal(all[1].steps_up, true)
    T.equal(cpu_sides:learnt().skill, 1.75)
  end
end

tests["outside a one-player Match it plays at its level and learns nothing"] = function()
  for _, case in ipairs({ { "playground", { "player", "cpu" } }, { "match", { "cpu", "cpu" } } }) do
    local session, cpu_sides = adaptive_session(case[1], case[2], 1)
    T.equal(#play_on(session, cpu_sides, 60), 0, case[1] .. "'s news")
    T.equal(cpu_sides:learnt(), nil)
    T.equal(cpu_sides.cpus[T.ORANGE].adaptive.skill, 1)
  end
end

-- Serves the CPU opponent on orange's side a Ball while it has a Magnet. Returns how long it held its Catch, in steps, or
-- nil if it played a Shot that isn't caught.
local function held_for(session, cpu_sides)
  while session.phase ~= "rally" do session:step(NOTHING, DT) end
  session.balls = { Ball.new({ x = 0, vx = 7.5 }) }
  PickupSupport.give(session, T.ORANGE, "magnet")
  local caught
  for step = 1, 5 / DT do
    local events = session:step(cpu_sides:inputs(session, NOTHING, DT), DT)
    cpu_sides:react(events)
    for _, event in ipairs(events) do
      if event.type == "catch" then caught = step end
      if event.type == "return" then return caught and step - caught end
    end
  end
end

tests["a CPU opponent with a Magnet can hold a Catch, and lets go of it in time"] = function()
  for level = 1, Adaptive.LEVEL do
    local catches = 0
    for seed = 1, 10 do
      local steps
      if level == Adaptive.LEVEL then
        steps = held_for(adaptive_session("match", { "player", "cpu" }, seed))
      else
        steps = held_for(cpu_match(level, seed))
      end
      if steps then
        catches = catches + 1
        T.ok(steps <= 180, steps .. " steps")
      end
    end
    T.ok(catches > 0, "no Catch at level " .. level)
  end
end

tests["at a fixed CPU level nothing is learnt"] = function()
  local session, cpu_sides = cpu_match(CHAMPION, 1)
  T.equal(#play_on(session, cpu_sides, 30), 0)
  T.equal(cpu_sides:learnt(), nil)
end

return tests
