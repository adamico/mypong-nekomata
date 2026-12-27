local Saved = require("src.saved")
local T = require("tests.support")

local tests = {}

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
