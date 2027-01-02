-- What's kept between visits, and what becomes of a damaged entry.

local Online = require("src.online")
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

-- The file version 1.1.1 itself wrote, key for key, after a Match it couldn't post, for a player who had signed.
local SAVED_BY_1_1_1 = {
  adaptive = {
    book = {
      shot = {
        place = { misses = 2, tries = 51 }, plain = { misses = 2, tries = 50 },
        ricochet = { misses = 0, tries = 14 }, smash = { misses = 1, tries = 57 },
      },
      side = { down = { misses = 2, tries = 96 }, up = { misses = 3, tries = 76 } },
    },
    skill = 2.75,
  },
  cpu_level = 5,
  highscore = 755,
  leaderboard = {
    player = { id = "ebf2c27c241cd1a839369848d6714a10", letters = "NEK", posting = true, refused = {} },
    unsent = { rules = 1, score = 755, seconds = 364, start_wave = 1, wave = 1 },
  },
  mouse_player = 1,
}

local RULES = Online.SETTINGS.rules

local function copy(value)
  if type(value) ~= "table" then return value end
  local copied = {}
  for key, field in pairs(value) do copied[key] = copy(field) end
  return copied
end

tests["what the Adaptive CPU level has learnt comes back, with the rest"] = function()
  local saved = Saved.from({ rules = RULES, highscore = 5, cpu_level = 5, adaptive = LEARNT })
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
  local saved = Saved.from({ rules = RULES, highscore = 235, adaptive = damaged })
  T.equal(saved.highscore, 235)
  T.equal(saved.adaptive.skill, 1)
  T.equal(saved.adaptive.book.shot.smash.tries, 0)
  T.equal(saved.adaptive.book.shot.plain.tries, 9)
  T.equal(saved.adaptive.book.side.down.misses, 3)
  for _, nothing in ipairs({ "junk", 5, false }) do
    T.equal(Saved.from({ rules = RULES, highscore = 235, adaptive = nothing }).adaptive.skill, 1)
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
  local saved = Saved.from({ rules = RULES, highscore = 235, cpu_level = 4 })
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
    local saved = Saved.from({ rules = RULES, highscore = damaged, cpu_level = 3 })
    T.equal(saved.highscore, 0, "with " .. tostring(damaged))
    T.equal(saved.cpu_level, 3)
  end
  for _, damaged in ipairs({ "PRO", 0, 99, 2.5, {}, false }) do
    local saved = Saved.from({ rules = RULES, highscore = 235, cpu_level = damaged })
    T.equal(saved.cpu_level, 2, "with " .. tostring(damaged))
    T.equal(saved.highscore, 235)
  end
  T.equal(Saved.from({ rules = RULES, highscore = 235 }).cpu_level, 2)
end

tests["only more Points than the Highscore set a new one, and a Match without any to compare leaves it"] = function()
  local saved = Saved.from({ rules = RULES, highscore = 100 })
  for _, case in ipairs({ { nil, false, 100 }, { 95, false, 100 }, { 100, false, 100 }, { 105, true, 105 } }) do
    T.equal(Saved.beat_highscore(saved, case[1]), case[2], "new with " .. tostring(case[1]))
    T.equal(saved.highscore, case[3])
  end
  T.equal(Saved.beat_highscore(Saved.from(nil), 0), false, "a first Match without Points sets none")
end

tests["after 1.1.1 the Highscore starts again, and everything else is kept"] = function()
  local saved = Saved.from(SAVED_BY_1_1_1)
  T.equal(saved.highscore, 0)
  T.equal(saved.cpu_level, 5)
  T.equal(saved.mouse_player, 1)
  T.equal(saved.adaptive.skill, 2.75)
  T.equal(saved.adaptive.book.shot.smash.tries, 57)
  T.equal(saved.adaptive.book.side.up.misses, 3)
  T.equal(saved.leaderboard.player.posting, true)
  T.equal(saved.leaderboard.player.letters, "NEK")
  T.equal(saved.leaderboard.player.id, "ebf2c27c241cd1a839369848d6714a10")
  T.equal(saved.leaderboard.unsent, nil, "the Points that waited")
  T.equal(next(saved.achievements), nil, "there were no Achievements yet")
end

tests["a Highscore made since comes back on the next visit"] = function()
  local saved = Saved.from(SAVED_BY_1_1_1)
  T.equal(Saved.beat_highscore(saved, 300), true, "fewer Points than in 1.1.1 set a new one")
  T.equal(Saved.from(saved).highscore, 300)
end

return tests
