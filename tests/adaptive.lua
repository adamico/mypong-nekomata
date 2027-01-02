-- The Adaptive CPU level's rules: its skill, what it learns of its opponent, and what it keeps.

local Adaptive = require("src.adaptive")
local Ball = require("src.ball")
local T = require("tests.support")

local STEP = 0.25
local ACED = true
local BALL = Ball.new()

local tests = {}

-- Fails unless a Shot or a side has been tried and Missed on that often.
local function counted(count, tries, misses, what)
  T.equal(count.tries, tries, (what or "it") .. "'s tries")
  T.equal(count.misses, misses, (what or "it") .. "'s Misses")
end

tests["it steps up when the Ball goes past it, and eases off when it goes past its opponent"] = function()
  local adaptive = Adaptive.new({ skill = 1 })
  adaptive:rally_ended(BALL, true, false)
  T.equal(adaptive.skill, 1 + STEP)
  adaptive:rally_ended(BALL, false, false)
  adaptive:rally_ended(BALL, false, false)
  T.equal(adaptive.skill, 1 - STEP)
end

tests["an Ace moves it further, both ways"] = function()
  local adaptive = Adaptive.new({ skill = 1 })
  adaptive:rally_ended(BALL, true, ACED)
  T.equal(adaptive.skill, 1.375)
  adaptive:rally_ended(BALL, false, ACED)
  T.equal(adaptive.skill, 1)
end

tests["its skill stays between the weakest and the strongest CPU level"] = function()
  local adaptive = Adaptive.new({ skill = 2.9 })
  for _ = 1, 5 do adaptive:rally_ended(BALL, true, false) end
  T.equal(adaptive.skill, 3)
  for _ = 1, 30 do adaptive:rally_ended(BALL, false, false) end
  T.equal(adaptive.skill, 0)
  T.equal(Adaptive.new({ skill = 9 }).skill, 3)
  T.equal(Adaptive.new({ skill = -2 }).skill, 0)
end

tests["on a first visit it plays like a Club, and knows nothing of its opponent"] = function()
  local adaptive = Adaptive.new()
  T.equal(adaptive:strength().name, "CLUB")
  T.equal(adaptive:shot_lean("smash"), 1)
  T.equal(adaptive:side_lean(-1), 0)
end

tests["between two CPU levels it plays between them, and goes by the nearer one's name"] = function()
  local strength = Adaptive.new({ skill = 1.25 }):strength()
  T.equal(strength.name, "CLUB")
  T.near(strength.react, 0.185, 1e-12, "a quarter of the way from a Club's 0.2 to a Pro's 0.14")
  T.equal(Adaptive.new({ skill = 1.5 }):strength().name, "PRO")
  local champion = Adaptive.new({ skill = 3 }):strength()
  T.equal(champion.name, "CHAMPION")
  T.near(champion.react, 0.09, 1e-12)
end

tests["a Shot the opponent Missed counts as one that works, with the side it went to"] = function()
  local adaptive = Adaptive.new()
  adaptive:sent(BALL, "place", -1)
  adaptive:rally_ended(BALL, false, false)
  local book = adaptive:kept().book
  counted(book.shot.place, 1, 1, "a Placed shot")
  counted(book.side.up, 1, 1, "up")
  counted(book.side.down, 0, 0, "down")
end

tests["a Shot that came back counts as a try only"] = function()
  local adaptive = Adaptive.new()
  adaptive:sent(BALL, "smash", 1)
  adaptive:sent(BALL, "plain", 1)
  adaptive:rally_ended(BALL, true, false)
  counted(adaptive:kept().book.shot.smash, 1, 0, "a Smash")
  counted(adaptive:kept().book.shot.plain, 1, 0, "a Plain Return")
end

tests["only the last Shot of the Rally is credited, once"] = function()
  local adaptive = Adaptive.new()
  adaptive:sent(BALL, "smash", 1)
  adaptive:sent(BALL, "ricochet", -1)
  adaptive:rally_ended(BALL, false, false)
  adaptive:rally_ended(BALL, false, false)
  counted(adaptive:kept().book.shot.smash, 1, 0, "a Smash")
  counted(adaptive:kept().book.shot.ricochet, 1, 1, "a Ricochet")
end

tests["an Ace credits no Shot"] = function()
  local adaptive = Adaptive.new()
  adaptive:sent(BALL, "place", 1)
  adaptive:rally_ended(BALL, false, ACED)
  counted(adaptive:kept().book.shot.place, 1, 0, "a Placed shot")
end

tests["it leans towards the Shots and the side that work, within bounds"] = function()
  local adaptive = Adaptive.new()
  for _ = 1, 6 do
    adaptive:sent(BALL, "smash", 1)
    adaptive:rally_ended(BALL, false, false)
  end
  for _ = 1, 6 do
    adaptive:sent(BALL, "plain", -1)
    adaptive:rally_ended(BALL, true, false)
  end
  local smash, plain = adaptive:shot_lean("smash"), adaptive:shot_lean("plain")
  T.ok(smash > 1 and smash <= 2, "towards Smashes: " .. smash)
  T.ok(plain < 1 and plain >= 0.5, "away from Plain Returns: " .. plain)
  T.ok(adaptive:side_lean(1) > 0 and adaptive:side_lean(-1) < 0, "towards the side below")
end

tests["one made from what another kept goes on where it left off"] = function()
  local adaptive = Adaptive.new({ skill = 1 })
  adaptive:sent(BALL, "place", 1)
  adaptive:rally_ended(BALL, false, false)
  local again = Adaptive.new(adaptive:kept())
  T.equal(again.skill, 0.75)
  counted(again:kept().book.shot.place, 1, 1, "a Placed shot")
  counted(again:kept().book.side.down, 1, 1, "down")
end

tests["a damaged book is dropped piece by piece, keeping what is sound"] = function()
  local kept = Adaptive.new({ skill = 2, book = {
    shot = { smash = { tries = 3, misses = 1 }, place = { tries = -1, misses = 2 }, plain = "x", ricochet = { tries = 1 / 0, misses = 0 } },
    side = { up = { tries = 2 }, down = { tries = 5, misses = 4 } },
  } }):kept()
  T.equal(kept.skill, 2)
  counted(kept.book.shot.smash, 3, 1, "a Smash")
  counted(kept.book.shot.place, 0, 0, "a Placed shot")
  counted(kept.book.shot.plain, 0, 0, "a Plain Return")
  counted(kept.book.shot.ricochet, 0, 0, "a Ricochet")
  counted(kept.book.side.up, 0, 0, "up")
  counted(kept.book.side.down, 5, 4, "down")
end

tests["a damaged skill starts from Club again, and keeps a sound book"] = function()
  for _, damaged in ipairs({ "2", {}, true, 0 / 0, 1 / 0 }) do
    local kept = Adaptive.new({ skill = damaged, book = { shot = { smash = { tries = 3, misses = 1 } } } }):kept()
    T.equal(kept.skill, 1, "with " .. tostring(damaged))
    counted(kept.book.shot.smash, 3, 1, "a Smash")
  end
  for _, damaged in ipairs({ "junk", 5, {}, { book = 3 }, { book = { shot = 1, side = "x" } } }) do
    T.equal(Adaptive.new(damaged).skill, 1)
    counted(Adaptive.new(damaged):kept().book.shot.smash, 0, 0, "a Smash")
  end
end

tests["what it knows can't be changed from outside"] = function()
  local start = { skill = 1, book = { shot = { smash = { tries = 3, misses = 1 } } } }
  local adaptive = Adaptive.new(start)
  start.book.shot.smash.tries = 50
  adaptive:kept().book.shot.smash.tries = 50
  counted(adaptive:kept().book.shot.smash, 3, 1, "a Smash")
end

return tests
