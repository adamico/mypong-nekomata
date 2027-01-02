-- The Sound effect each event plays: which one, how often and from where.

local Effects = require("sounds.effects")
local Feedback = require("src.feedback")
local Paddle = require("src.paddle")
local T = require("tests.support")

local DT = T.DT
local CYAN, ORANGE = Paddle.new(T.LEFT), Paddle.new(T.RIGHT)

-- Runs `steps` rules steps through a fresh Feedback, one a frame. `events_at` gives each step's
-- events, and `options` are for `Feedback.new`. Returns the Sound effects asked for: each one's key, options and time.
local function heard(steps, events_at, session, options)
  local played, now, real = {}, 0, Effects.play
  Effects.play = function(key, options)
    table.insert(played, { key = key, options = options or {}, at = now })
  end
  local ok, message = pcall(function()
    local feedback = Feedback.new(options)
    for step = 1, steps do
      now = step * DT
      Feedback.react(feedback, events_at(step) or {}, session)
      Feedback.update(feedback, DT)
    end
  end)
  Effects.play = real
  if not ok then error(message, 0) end
  return played
end

-- The one Sound effect `event` plays at once, in a Rally of so many Speed steps.
local function sound_of(event, speed_steps)
  local played = heard(1, function() return { event } end, { rally = { steps = speed_steps or 0 }, sides = { "player", "cpu" } })
  T.equal(#played, 1, "Sound effects of a " .. event.type)
  return played[1]
end

local function touch(paddle, first)
  return { type = "side_touch", paddle = paddle, first = first, x = paddle.side * 13.6, z = 0 }
end

local tests = {}

tests["a Ball resting against a Paddle sounds again and again, but never faster than ten times a second"] = function()
  local played = heard(120, function(step) return { touch(CYAN, step == 1) } end)
  T.ok(#played >= 5 and #played <= 10, #played .. " sounds in a second")
  for i = 2, #played do T.ok(played[i].at - played[i - 1].at >= 0.1 - 1e-9, "a tenth of a second between two sounds") end
end

tests["a Ball that keeps leaving a Paddle and touching it again sounds no more often"] = function()
  local played = heard(120, function(step) if step % 3 == 0 then return { touch(CYAN, true) } end end)
  T.ok(#played >= 5 and #played <= 10, #played .. " sounds in a second")
end

tests["one Paddle's Side touch doesn't hush the other's"] = function()
  local played = heard(2, function(step) return { touch(step == 1 and CYAN or ORANGE, true) } end)
  T.equal(#played, 2, "Sound effects")
end

tests["each sound comes from its place on the Court"] = function()
  local at_cyan, at_orange = -14 / 16, 14 / 16
  for _, case in ipairs({
    { { type = "wall", x = -8, z = 9.6 }, -0.5 },
    { { type = "return", kind = "plain", paddle = ORANGE, x = 12, z = 0 }, 0.75 },
    { { type = "return", kind = "smash", wound = 2, paddle = CYAN, x = -12, z = 0 }, -0.75 },
    { { type = "return", kind = "block", paddle = CYAN, x = -12, z = 0 }, -0.75 },
    { touch(ORANGE, true), 0.85 },
    { { type = "twist", paddle = CYAN }, at_cyan },
    { { type = "wind_up", paddle = ORANGE, step = 2 }, at_orange },
    { { type = "swing", paddle = CYAN }, at_cyan },
    { { type = "stagger", paddle = ORANGE }, at_orange },
    { { type = "miss", player = 2, side = 1, earned = { 0, 0 } }, 1 },
    { { type = "ace", side = -1, earned = { 0, 0 } }, -1 },
    { { type = "lost_ball", player = 2, side = 1, earned = { 0, 0 } }, 1 },
    { { type = "shield_save", player = 1, side = -1, z = 0 }, -1 },
    { { type = "pickup_appeared", kind = "shield", z = 0 }, 0 },
    { { type = "pickup_collected", kind = "shield", player = 1, z = 0 }, 0 },
    { { type = "catch", paddle = ORANGE, x = 8, z = 0 }, 0.5 },
  }) do
    T.near(sound_of(case[1]).options.pan or 0, case[2], 1e-9, case[1].kind or case[1].type)
  end
end

tests["a Plain Return is played at the Rally's Speed steps, a Smash at its wind-up"] = function()
  local plain = sound_of({ type = "return", kind = "plain", paddle = CYAN, wound = 0, x = 0, z = 0 }, 2.5)
  T.equal(plain.key, "plain_return")
  T.equal(plain.options.speed_steps, 2.5, "Speed steps")
  local smash = sound_of({ type = "return", kind = "smash", paddle = CYAN, wound = 3, x = 0, z = 0 }, 2.5)
  T.equal(smash.key, "smash")
  T.equal(smash.options.wind_up, 3, "wind-up")
end

tests["only a lone player's own Miss sounds like a loss, not one that wins them the Rally"] = function()
  for _, case in ipairs({
    { { "player", "cpu" }, 1, "miss" }, { { "player", "cpu" }, 2, "rally_won" },
    { { "cpu", "player" }, 1, "rally_won" }, { { "cpu", "player" }, 2, "miss" },
    { { "player", "player" }, 1, "rally_won" }, { { "player", "player" }, 2, "rally_won" },
  }) do
    local sides, player, key = table.unpack(case)
    local event = { type = "miss", player = player, side = player == 1 and -1 or 1, earned = { 0, 0 } }
    local played = heard(1, function() return { event } end, { rally = { steps = 0 }, sides = sides })
    T.equal(#played, 1, "Sound effects")
    T.equal(played[1].key, key, table.concat(sides, " against ") .. ", missed by player " .. player)
  end
end

tests["a Lost Ball shows a notice of who it pays"] = function()
  local feedback = Feedback.new({ silent = true })
  Feedback.react(feedback, { { type = "lost_ball", player = CYAN.player, side = -1, earned = { 0, 50 } } }, {})
  T.equal(feedback.notice.text, "LOST BALL: ORANGE +50")
end

tests["a silent one plays none of them, not even the Points' later on"] = function()
  local session = { rally = { steps = 0 }, sides = { "player", "cpu" } }
  local events = {
    { type = "serves_in" }, { type = "paddles_in" }, { type = "ball_in" }, { type = "served", side = -1 },
    { type = "twist", paddle = CYAN }, { type = "wind_up", paddle = CYAN, step = 2 }, { type = "swing", paddle = CYAN },
    { type = "wall", x = 0, z = 9.6 }, { type = "end_wall", side = 1 }, touch(CYAN, true), { type = "stagger", paddle = CYAN },
    { type = "return", kind = "smash", wound = 3, paddle = CYAN, x = 0, z = 0 }, { type = "extra_serve" },
    { type = "pickup_appeared", kind = "shield", z = 0 }, { type = "pickup_collected", kind = "shield", player = 1, z = 0 },
    { type = "shield_save", player = 1, side = -1, z = 0 }, { type = "catch", paddle = CYAN, x = -13, z = 0 },
    { type = "lost_ball", player = 2, side = 1, earned = { 50, 0 } },
    { type = "ace", side = 1, earned = { 50, 0 } }, { type = "miss", player = 2, side = 1, earned = { 20, 10 } },
    { type = "finished", winner = 1, points = { 70, 10 } },
  }
  local function at_first(step) return step == 1 and events or nil end
  T.equal(#heard(120, at_first, session), #events + 4, "Sound effects of one that isn't, with the Points'")
  T.equal(#heard(120, at_first, session, { silent = true }), 0, "Sound effects")
end

return tests
