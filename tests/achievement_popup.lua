-- The pop-up that says which Achievement was unlocked: when it shows, and where it never does.

local AchievementBook = require("src.achievement_book")
local AchievementIcons = require("src.achievement_icons")
local AchievementPopup = require("src.achievement_popup")
local AchievementSupport = require("tests.achievement_support")
local Activity = require("src.activity")
local Ball = require("src.ball")
local Devices = require("src.devices")
local Effects = require("sounds.effects")
local Library = require("libraries.achievements")
local Online = require("src.online")
local Saved = require("src.saved")
local Scenes = require("src.scenes")
local SaveClearing = require("src.save_clearing")
local T = require("tests.support")
local View = require("src.view")

local tests = {}

local DT = 1 / 60
local ONE_PLAYER = { "player", "cpu" }

local LIST = {}
for _, id in ipairs({ "first", "second", "third" }) do
  table.insert(LIST, { id = id, name = "The " .. id, how = "Do it", on = {} })
end

-- Runs `play(game)` with three Achievements that nothing earns by itself, on a stand-in for the sounds and the saved
-- file. `game` has the `state`, the Sound effects `heard`, by key, and how often something was `stored`.
local function with_game(play)
  local real = { play = Effects.play, store = Saved.store }
  local game = {
    heard = {}, stored = 0,
    state = { time = 0, saved = Saved.from(nil), devices = Devices.new(), activity = Activity.new() },
  }
  Effects.play = function(key) game.heard[key] = (game.heard[key] or 0) + 1 end
  Saved.store = function() game.stored = game.stored + 1 end

  function game.start(sides, kind)
    game.state.setup = { kind = kind or "match", sides = sides }
    Scenes:change(game.state, kind == "attract" and "attract" or "play")
  end
  function game.unlock(...)
    for _, id in ipairs({ ... }) do Library.unlock(game.state.achievements, id) end
  end
  -- A Rally under way, with the Ball about to leave past orange after a Return of cyan's. `serves` are left.
  function game.end_rally(serves)
    local session = game.state.session
    session.opening.time = math.huge
    session.phase, session.match.serves_left, session.rally.returns = "rally", serves, { 1, 0 }
    local ball = session.balls[1]
    ball.x, ball.z, ball.vx, ball.vz = 15, 0, 9, 0
  end
  -- Passes `seconds`, and returns the names shown in that time, in order. None may show while the Ball is in play.
  function game.run(seconds, dt)
    local names, last = {}, AchievementPopup.showing(game.state)
    for _ = 1, util.round(seconds / (dt or DT)) do
      Scenes:update(game.state, dt or DT)
      local now = AchievementPopup.showing(game.state)
      T.ok(not now or game.state.scene ~= "play" or game.state.session.phase ~= "rally", "it shows while the Ball is in play")
      if now and now ~= last then table.insert(names, now) end
      last = now
    end
    return names
  end

  local ok, message = pcall(AchievementSupport.with_list, LIST, function()
    game.state.online = Online.new(game.state.saved)
    AchievementBook.start(game.state)
    play(game)
  end)
  Effects.play, Saved.store = real.play, real.store
  if not ok then error(message, 0) end
end

tests["what was unlocked in a Rally is told once it's over, and never while the Ball is in play"] = function()
  for _, dt in ipairs({ 1 / 240, 1 / 60, 1 / 30, 1 / 10 }) do
    with_game(function(game)
      game.start(ONE_PLAYER)
      game.end_rally(5)
      game.unlock("first")
      T.same_list(game.run(3, dt), { "The first" }, ("at %d frames a second"):format(1 / dt))
      T.equal(game.state.session.phase, "rally", "the next Serve")
      T.equal(game.heard.achievement_unlocked, 1, "times its Sound effect played")
    end)
  end
end

tests["several are told one after another, and what doesn't fit before the next Serve waits for the next pause"] = function()
  with_game(function(game)
    game.start(ONE_PLAYER)
    game.end_rally(5)
    game.unlock("first", "second", "third")
    T.same_list(game.run(2.5), { "The first" }, "after the first Rally")
    game.end_rally(4)
    T.same_list(game.run(2.5), { "The second" }, "after the second")
    game.end_rally(3)
    T.same_list(game.run(2.5), { "The third" }, "after the third")
    game.end_rally(2)
    T.same_list(game.run(2.5), {}, "after the fourth")
  end)
end

tests["its Sound effect comes after those of the Points"] = function()
  with_game(function(game)
    game.start(ONE_PLAYER)
    game.end_rally(5)
    game.state.session.rally.returns = { 3, 3 } -- so that both players earn Points
    game.unlock("first")
    local time, at = 0, {}
    Effects.play = function(key) at[key] = time end -- the last time it played
    for _ = 1, 120 do
      time = time + DT
      game.run(DT)
    end
    T.ok(at.points, "the Points sound")
    T.ok(at.achievement_unlocked >= at.points + 0.15, "once they've been heard")
  end)
end

tests["a Lost Ball tells nothing, as the Rally goes on"] = function()
  with_game(function(game)
    game.start(ONE_PLAYER)
    game.end_rally(5)
    local session = game.state.session
    local other = Ball.new()
    other.x, other.z, other.vx, other.vz = 0, 0, 0, 0
    table.insert(session.balls, other)
    game.unlock("first")
    T.same_list(game.run(3), {})
    T.equal(#session.balls, 1, "Balls in play")
  end)
end

tests["those of a Match's last Rally are told one after another on its end screen"] = function()
  with_game(function(game)
    game.start(ONE_PLAYER)
    game.end_rally(1)
    game.unlock("first", "second")
    T.same_list(game.run(0.75), {}, "before the end screen")
    T.same_list(game.run(6), { "The first", "The second" }, "on it")
    T.equal(game.state.scene, "match_end")
    T.equal(game.heard.achievement_unlocked, 2, "times its Sound effect played")
  end)
end

tests["one that's cut short once its Sound effect has played isn't told again"] = function()
  with_game(function(game)
    game.start(ONE_PLAYER)
    game.end_rally(1)
    game.unlock("first", "second")
    repeat game.run(DT) until game.heard.achievement_unlocked
    T.equal(AchievementPopup.showing(game.state), "The first")
    Scenes:change(game.state, "title")
    game.start(ONE_PLAYER)
    T.same_list(game.run(3.5), { "The second" }, "before the first Serve")
  end)
end

tests["leaving the end screen early loses nothing: what it has yet to tell with its Sound effect waits for the next Match"] = function()
  with_game(function(game)
    game.start(ONE_PLAYER)
    game.end_rally(1)
    game.unlock("first", "second")
    repeat game.run(DT) until AchievementPopup.showing(game.state)
    T.equal(game.state.scene, "match_end")
    Scenes:change(game.state, "title")
    T.equal(game.heard.achievement_unlocked, nil, "times its Sound effect played by then")
    game.start(ONE_PLAYER)
    T.same_list(game.run(3.5), { "The first" }, "before the first Serve")
    T.equal(game.heard.achievement_unlocked, 1, "times its Sound effect played")
    game.end_rally(5)
    T.same_list(game.run(2.5), { "The second" }, "after the first Rally")
  end)
end

tests["a two-player Match, the Playground and Attract mode never show one, even of what waits from before"] = function()
  for _, case in ipairs({ { { "player", "player" } }, { ONE_PLAYER, "playground" }, { { "cpu", "cpu" }, "attract" } }) do
    with_game(function(game)
      game.unlock("first")
      game.start(case[1], case[2])
      if game.state.session.match then game.end_rally(1) end
      T.same_list(game.run(2.5), {}, case[2] or "two players")
      if game.state.session.match then T.ok(game.state.session.finished, "the end of the Match") end
      Scenes:change(game.state, "title")
      game.start(ONE_PLAYER)
      T.same_list(game.run(3), { "The first" }, "in the next one-player Match")
    end)
  end
end

tests["Clear Save Data takes away the one being told"] = function()
  with_game(function(game)
    game.start(ONE_PLAYER)
    game.end_rally(5)
    game.unlock("first", "second")
    game.run(1)
    T.equal(AchievementPopup.showing(game.state), "The first")
    game.state.saved_at_pause = true -- a file that's gone by now
    SaveClearing.update(game.state)
    T.equal(AchievementPopup.showing(game.state), nil, "once cleared")
    T.same_list(game.run(3), {})
    game.end_rally(4)
    T.same_list(game.run(3), {}, "after the next Rally")
  end)
end

tests["telling one saves nothing: it was saved as it was unlocked"] = function()
  with_game(function(game)
    game.start(ONE_PLAYER)
    game.unlock("first")
    game.run(1)
    T.equal(AchievementPopup.showing(game.state), "The first")
    T.equal(game.stored, 0, "times something was saved")
  end)
end

-- What the end screen draws, by the function of `gfx` that draws it.
local function drawn(state)
  local calls, real = {}, gfx
  gfx = setmetatable({}, { __index = function(_, name)
    calls[name] = calls[name] or {}
    return function(...) table.insert(calls[name], { ... }) end
  end })
  local ok, message = pcall(Scenes.draw, Scenes, state)
  gfx = real
  if not ok then error(message, 0) end
  return calls
end

tests["on the end screen it's clear of the Serves left, the Points and the result"] = function()
  with_game(function(game)
    game.start(ONE_PLAYER)
    game.end_rally(1)
    game.unlock("first")
    repeat game.run(DT) until game.heard.achievement_unlocked
    local calls = drawn(game.state)
    local panel, result, serve_left
    for _, rect in ipairs(calls.rect) do
      local width = rect[3]
      if width == 292 then result = rect elseif width ~= AchievementIcons.SIZE then panel = rect end
    end
    for _, circle in ipairs(calls.circ_fill) do
      if circle[1] == View.WIDTH / 2 and circle[2] < View.COURT.y then serve_left = serve_left or circle end
    end
    local top, bottom = panel[2], panel[2] + panel[4]
    T.ok(top > serve_left[2] + serve_left[3], "the Serves left")
    T.ok(bottom < result[2], "the result")
    local _, points_y = View.to_screen(0, -7)
    T.ok(bottom < points_y - 9, "the Points, whose digits reach 9 pixels above their middle")
  end)
end

return tests
