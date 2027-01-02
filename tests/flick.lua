-- How a flick of the mouse points a Twist.

local Flick = require("src.flick")
local Paddle = require("src.paddle")
local Random = require("src.random")
local Session = require("src.session")
local T = require("tests.support")

local UP, DOWN = -1, 1

local tests = {}

tests["a still mouse points nowhere"] = function()
  local dir, aim = Flick.read(2, 2, 7.5)
  T.equal(dir, 0)
  T.equal(aim, 2)
  T.equal((Flick.read(2, 2.02, 7.5)), 0, "for a mouse that barely trembles")
end

tests["a flick points the way it went, up or down"] = function()
  T.equal((Flick.read(2, 1.9, 7.5)), UP)
  T.equal((Flick.read(2, 2.1, 7.5)), DOWN)
end

tests["the first aim points nowhere, wherever it is"] = function()
  local dir, aim = Flick.read(nil, 5, 7.5)
  T.equal(dir, 0)
  T.equal(aim, 5)
end

tests["an aim past the end of the Court stops where a Paddle does, and points no further"] = function()
  local dir, aim = Flick.read(7, 30, 7.5)
  T.equal(dir, DOWN)
  T.equal(aim, 7.5)
  dir, aim = Flick.read(7.5, 40, 7.5)
  T.equal(dir, 0)
  T.equal(aim, 7.5)
  T.equal(select(2, Flick.read(nil, -30, 7.5)), -7.5)
end

-- What the rules are given, step by step, for one player's inputs.
local function pointed(flick, inputs, hitstop, paddle)
  local seen = {}
  for i, input in ipairs(inputs) do
    input.fire = false
    seen[i] = flick:inputs({ hitstop = hitstop or 0, paddles = { paddle or Paddle.new(T.LEFT) } }, { input })[1]
  end
  return seen
end

tests["a flick points for the one step it's in, and the frame's other steps stay still"] = function()
  local aims = { { dir = 0, aim = 1 }, { dir = 0, aim = 2 }, { dir = 0, aim = 2 }, { dir = 0, aim = 1 } }
  local seen = pointed(Flick.new(), aims)
  T.same_list(T.pluck(seen, "dir"), { 0, DOWN, 0, UP })
  T.same_list(T.pluck(seen, "aim"), { 1, 2, 2, 1 })
  T.equal(aims[2].dir, 0, "the input it was given")
end

tests["a Paddle that changes length under a still mouse past its end points nowhere, and its aim stays inside the Walls"] = function()
  local flick, paddle, beyond = Flick.new(), Paddle.new(T.LEFT), { { dir = 0, aim = 9 } }
  T.equal(pointed(flick, beyond, 0, paddle)[1].aim, 7.5)
  for _, case in ipairs({ { 3.15, 6.45 }, { 2.1, 7.5 } }) do
    paddle:resize(case[1])
    local seen = pointed(flick, beyond, 0, paddle)[1]
    T.equal(seen.dir, 0)
    T.near(seen.aim, case[2], 1e-9)
  end
end

tests["once the keys have had the Paddle, the mouse starts from a first aim again"] = function()
  local seen = pointed(Flick.new(), { { dir = 0, aim = 1 }, { dir = UP }, { dir = 0 }, { dir = 0, aim = 5 }, { dir = 0, aim = 4 } })
  T.same_list(T.pluck(seen, "dir"), { 0, UP, 0, 0, UP })
end

tests["a flick made while a Smash freezes play counts once it goes on"] = function()
  local flick = Flick.new()
  pointed(flick, { { dir = 0, aim = 1 } })
  pointed(flick, { { dir = 0, aim = 3 } }, 0.02)
  T.equal(pointed(flick, { { dir = 0, aim = 3 } })[1].dir, DOWN)
end

tests["holding Fire and flicking Twists the way of the flick"] = function()
  local flick, session = Flick.new(), Session.new({
    kind = "match", sides = { "player", "player" }, random = Random.new(1), pickup_random = Random.new(1),
  })
  local twists = {}
  local function play(seconds, input)
    for _ = 1, seconds * 120 do
      for _, event in ipairs(session:step(flick:inputs(session, { input, { dir = 0, fire = false } }), T.DT)) do
        if event.type == "twist" then table.insert(twists, event.paddle.player) end
      end
    end
  end
  play(3, { dir = 0, fire = false, aim = 2 })
  play(0.2, { dir = 0, fire = true, aim = 2 })
  T.equal(#twists, 0, "Twists before the flick")
  play(0.2, { dir = 0, fire = true, aim = 1.5 })
  T.same_list(twists, { T.CYAN })
  T.equal(session.paddles[1].stroke.face, UP)
  T.equal(session.paddles[1].z, 2)
end

return tests
