-- What each event looks like: sparks, ripples, shake and Paddles that squash, give way or grow.

local Ball = require("src.ball")
local Growth = require("src.growth")
local Impact = require("src.impact")
local Paddle = require("src.paddle")
local Random = require("src.random")
local Session = require("src.session")
local Sparks = require("src.sparks")
local Support = require("tests.support")
local Trail = require("src.trail")

local DT, equal, ok = Support.DT, Support.equal, Support.ok

-- Plays a Match for `seconds` with both players following the Ball and Swinging at it, and hands
-- each step to `watch`. Returns every step's Ball and Points as text.
local function play(seconds, watch)
  local session = Session.new({ kind = "match", sides = { "player", "player" }, random = Random.new(7) })
  local lines, seen = {}, {}
  for step = 1, seconds / DT do
    local inputs = {}
    for i, paddle in ipairs(session.paddles) do
      local ball = session.balls[1]
      local gap, away = ball.z - paddle.z, math.abs(paddle.side * 14 - ball.x)
      local coming = ball.vx * paddle.side > 0
      local offset = i == 1 and 1 or -1
      local dir = math.abs(gap - offset) < 0.2 and 0 or (gap > offset and 1 or -1)
      local reach = math.abs(ball.vx) * 0.03 + 1
      local wind = coming and away > reach and away < reach + math.abs(ball.vx) * 0.25
      inputs[i] = { dir = wind and 1 or dir, fire = wind }
    end
    local events = session:step(inputs, DT)
    for _, event in ipairs(events) do seen[event.kind or event.type] = true end
    if watch then watch(events, session, step) end
    local points = session.match:points()
    lines[step] = ("%.17g %.17g %d %d"):format(session.balls[1].x, session.balls[1].z, points[1], points[2])
  end
  return lines, seen
end

return {
  ["the looks never change how a Match plays"] = function()
    local impact = Impact.new()
    local plain = play(60)
    local shown, seen = play(60, function(events, session, step)
      Impact.react(impact, events, session)
      if step % 2 == 0 then Impact.update(impact, 2 * DT) end
    end)
    for _, kind in ipairs({ "plain", "smash", "block", "wall", "miss" }) do
      ok(seen[kind], "the Match should have a " .. kind)
    end
    Support.same_list(shown, plain, "the Match")
  end,

  ["a Paddle grows from its usual length and place, and shrinks back, within a moment"] = function()
    local growth, paddle = Growth.new(), Paddle.new(Support.LEFT)
    local function shown() return paddle.half_h - growth.length, paddle.z + growth.slide end
    local function check(half_h, z, tolerance)
      local now_half_h, now_z = shown()
      Support.near(now_half_h, half_h, tolerance, "half its length")
      Support.near(now_z, z, tolerance, "its place")
    end
    paddle.z = 7.5 -- against the Wall
    Growth.follow(growth, paddle)
    check(2.1, 7.5, 1e-9)
    paddle:resize(3.15)
    Growth.follow(growth, paddle)
    check(2.1, 7.5, 1e-9)
    Growth.update(growth, 0.05)
    local half_h, z = shown()
    ok(half_h > 2.3 and half_h < 3, "it's growing")
    Support.near(half_h + z, 9.6, 1e-9, "its end stays at the Wall")
    Growth.update(growth, 0.5)
    check(3.15, 6.45, 0.01)
    paddle:resize(2.1)
    Growth.follow(growth, paddle)
    check(3.15, 6.45, 0.01)
    Growth.update(growth, 0.5)
    check(2.1, 6.45, 0.01)
  end,

  ["sparks never pile up past their most"] = function()
    local sparks = {}
    for _ = 1, 20 do
      Sparks.throw(sparks, { x = 0, z = 0, count = 50, colours = { 1 }, speed = 10, life = 1 })
    end
    equal(#sparks, Sparks.MOST, "sparks")
    Sparks.update(sparks, 1)
    equal(#sparks, 0, "sparks a second later")
  end,

  ["each Ball leaves a trail of its own, which runs out once it's no longer in play"] = function()
    local one, two = Ball.new({ x = 1 }), Ball.new({ x = 2 })
    one.smashed, two.blocked = true, true
    local session, trails = { phase = "rally", hitstop = 0, balls = { one, two } }, {}
    for _ = 1, 5 do Trail.follow(trails, session) end
    Support.same_list(Support.pluck(trails, "ball"), { one, two })
    equal(trails[1][5].look, "fire")
    equal(trails[2][5].look, "dull")
    session.balls = { two }
    for _ = 1, 5 do Trail.follow(trails, session) end
    Support.same_list(Support.pluck(trails, "ball"), { two })
    equal(#trails[1], 10, "places of the one still in play")
  end,
}
