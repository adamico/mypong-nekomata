-- What's kept between visits, and what becomes of a damaged entry.

local Saved = require("src.saved")
local T = require("tests.support")

local tests = {}

local LEARNT = {
  skill = 2.25,
  book = {
    shot = {
      plain = { tries = 9, misses = 1 }, smash = { tries = 4, misses = 3 },
      place = { tries = 2, misses = 0 }, ricochet = { tries = 0, misses = 0 },
    },
    side = { up = { tries = 8, misses = 1 }, down = { tries = 7, misses = 3 } },
  },
}

local function copy(value)
  if type(value) ~= "table" then return value end
  local copied = {}
  for key, field in pairs(value) do copied[key] = copy(field) end
  return copied
end

tests["what the Adaptive CPU level has learnt comes back, with the rest"] = function()
  local saved = Saved.from({ highscore = 5, cpu_level = 5, adaptive = LEARNT })
  T.equal(saved.cpu_level, 5, "the CPU level")
  T.equal(saved.adaptive.skill, 2.25)
  for kind, counts in pairs(LEARNT.book) do
    for what, count in pairs(counts) do
      T.equal(saved.adaptive.book[kind][what].tries, count.tries, what .. "'s tries")
      T.equal(saved.adaptive.book[kind][what].misses, count.misses, what .. "'s Misses")
    end
  end
end

tests["a damaged piece of what it has learnt is dropped, and the rest is kept"] = function()
  local damaged = copy(LEARNT)
  damaged.book.shot.smash.misses = "many"
  damaged.skill = "PRO"
  local saved = Saved.from({ highscore = 235, adaptive = damaged })
  T.equal(saved.highscore, 235)
  T.equal(saved.adaptive.skill, 1)
  T.equal(saved.adaptive.book.shot.smash.tries, 0)
  T.equal(saved.adaptive.book.shot.plain.tries, 9)
  T.equal(saved.adaptive.book.side.down.misses, 3)
  for _, nothing in ipairs({ "junk", 5, false }) do
    T.equal(Saved.from({ highscore = 235, adaptive = nothing }).adaptive.skill, 1)
  end
end

tests["Points still to be posted come back, and damaged ones are dropped"] = function()
  local saved = Saved.from({ unposted = { points = 650, seconds = 240 } })
  T.equal(saved.unposted.points, 650)
  T.equal(saved.unposted.seconds, 240)
  for _, damaged in ipairs({ "650", { points = 650 }, { points = -1, seconds = 5 }, { points = "many", seconds = 5 } }) do
    T.equal(Saved.from({ unposted = damaged }).unposted.points, 0)
  end
end

tests["each visit's Adaptive level starts from a state of its own"] = function()
  Saved.from(nil).adaptive.book.shot.smash.tries = 50
  T.equal(Saved.from(nil).adaptive.book.shot.smash.tries, 0)
end

tests["on a first visit there's no Highscore, and the CPU level is Club"] = function()
  for _, nothing in ipairs({ false, "a damaged file", 5, {} }) do
    local saved = Saved.from(nothing or nil)
    T.equal(saved.highscore, 0)
    T.equal(saved.cpu_level, 2)
  end
end

tests["what was saved comes back"] = function()
  local saved = Saved.from({ highscore = 235, cpu_level = 4 })
  T.equal(saved.highscore, 235)
  T.equal(saved.cpu_level, 4)
end

tests["who has the mouse is no one at first, then whoever it was given to"] = function()
  for _, case in ipairs({ { nil, 0 }, { 0, 0 }, { 1, 1 }, { 2, 2 }, { 3, 0 }, { -1, 0 }, { "1", 0 } }) do
    T.equal(Saved.from({ mouse_player = case[1] }).mouse_player, case[2], "with " .. tostring(case[1]))
  end
end

tests["a damaged or missing entry falls back to its default, and the rest is kept"] = function()
  for _, damaged in ipairs({ "235", -5, 1.5, 1 / 0, {}, true }) do
    local saved = Saved.from({ highscore = damaged, cpu_level = 3 })
    T.equal(saved.highscore, 0, "with " .. tostring(damaged))
    T.equal(saved.cpu_level, 3)
  end
  for _, damaged in ipairs({ "PRO", 0, 99, 2.5, {}, false }) do
    local saved = Saved.from({ highscore = 235, cpu_level = damaged })
    T.equal(saved.cpu_level, 2, "with " .. tostring(damaged))
    T.equal(saved.highscore, 235)
  end
  T.equal(Saved.from({ highscore = 235 }).cpu_level, 2)
end

tests["only more Points than the Highscore set a new one, and a Match without any to compare leaves it"] = function()
  local saved = Saved.from({ highscore = 100 })
  for _, case in ipairs({ { nil, false, 100 }, { 95, false, 100 }, { 100, false, 100 }, { 105, true, 105 } }) do
    T.equal(Saved.beat_highscore(saved, case[1]), case[2], "new with " .. tostring(case[1]))
    T.equal(saved.highscore, case[3])
  end
  T.equal(Saved.beat_highscore(Saved.from(nil), 0), false, "a first Match without Points sets none")
end

return tests
