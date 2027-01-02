-- Attract mode on screen: when the title goes to it, what its keys do, and that it has no Sound effects and saves nothing.

local AchievementBook = require("src.achievement_book")
local Activity = require("src.activity")
local Adaptive = require("src.adaptive")
local Controls = require("src.controls")
local Devices = require("src.devices")
local Effects = require("sounds.effects")
local Music = require("src.music")
local Online = require("src.online")
local Saved = require("src.saved")
local Scenes = require("src.scenes")
local T = require("tests.support")

local tests = {}

local DT = 1 / 60
local PAD = 2 -- a gamepad's player number
local LONGEST = 1200 -- seconds: a Match is over well before this

-- Runs `play(game)` with the scenes as main.lua runs them, from the title, on stand-ins for the devices, the sounds
-- and the saved file. `game` has the `state`, how many `sounds` were asked for and how often something was
-- `stored`, and `game.run(seconds, touch)`, which passes the time and returns the scene it's then in. `touch`, if
-- there is one, is what's pressed in its first frame: `keys`, the gamepad's `buttons`, a `click`, or the `mouse`'s x.
local function with_game(play)
  local real = { input = input, song = song, store = Saved.store, play = Effects.play }
  local now = { mouse = 100 }
  local game = {
    sounds = 0, stored = 0,
    state = { time = 0, saved = Saved.from({ rules = Online.SETTINGS.rules, highscore = 40, cpu_level = 1 }), devices = Devices.new(), activity = Activity.new() },
  }
  local function key(code) return now.keys == code end
  local function button(action, number) return number == PAD and now.buttons == action end
  local function sound() game.sounds = game.sounds + 1 end
  input = setmetatable({
    key_held = key, key_pressed = key, held = button, pressed = button,
    last_source = function(number) return number == PAD and real.input.SOURCE_GAMEPAD or real.input.SOURCE_KEYBOARD end,
    mouse = function() return now.mouse, 100 end,
    mouse_held = function() return now.click == true end,
    mouse_pressed = function() return now.click == true end,
    mouse_scroll = function() return 0 end,
  }, { __index = real.input })
  song = { compile = function() return 1 end, play = sound, stop = function() end }
  Saved.store = function() game.stored = game.stored + 1 end
  Effects.play = sound
  function game.run(seconds, touch)
    for name, value in pairs(touch or {}) do now[name] = value end
    for _ = 1, math.max(1, util.round(seconds / DT)) do
      Controls.update(game.state)
      Scenes:update(game.state, DT)
      Music.update(game.state)
      Activity.drawn(game.state.activity)
      now = { mouse = now.mouse }
    end
    return game.state.scene
  end
  AchievementBook.start(game.state)
  Scenes:change(game.state, "title")
  local ok, message = pcall(play, game)
  game.state.scene = "match_end"
  Music.update(game.state) -- stops any song, so that the next test's Music starts from its top
  input, song, Saved.store, Effects.play = real.input, real.song, real.store, real.play
  if not ok then error(message, 0) end
end

-- Leaves the title alone until Attract mode starts.
local function wait_for_attract(game)
  T.equal(game.run(10.1), "attract", "after 10 seconds")
end

tests["the title left alone for 10 seconds goes to Attract mode, and no sooner"] = function()
  with_game(function(game)
    T.equal(game.run(9.9), "title", "just before")
    T.equal(game.run(0.2), "attract", "just after")
    T.equal(game.state.session.kind, "attract")
  end)
end

tests["any device used on the title starts the 10 seconds again"] = function()
  with_game(function(game)
    for _, touch in ipairs({
      { keys = input.KEY_LEFT }, { keys = input.KEY_F9 }, { buttons = input.BTN3 }, { click = true }, { mouse = 101 },
    }) do
      game.run(9)
      T.equal(game.run(9, touch), "title", next(touch))
    end
    wait_for_attract(game)
  end)
end

tests["1, 2 and 3 start their kind of play from Attract mode, with who plays each side"] = function()
  for _, case in ipairs({
    { "KEY_1", "match", "player cpu" }, { "KEY_2", "match", "player player" }, { "KEY_3", "playground", "player cpu" },
  }) do
    with_game(function(game)
      wait_for_attract(game)
      T.equal(game.run(1, { keys = input[case[1]] }), "play", case[1])
      T.equal(game.state.session.kind, case[2])
      T.equal(table.concat(game.state.session.sides, " "), case[3])
    end)
  end
end

tests["anything else in Attract mode goes back to the title, where it does nothing"] = function()
  with_game(function(game)
    for _, touch in ipairs({
      { keys = input.KEY_SPACE }, { keys = input.KEY_D }, { keys = input.KEY_H }, { buttons = input.BTN1 },
      { buttons = input.BTN4 }, { buttons = input.UP }, { click = true }, { mouse = 101 },
    }) do
      wait_for_attract(game)
      T.equal(game.run(1, touch), "title", next(touch) .. " " .. tostring(select(2, next(touch))))
    end
    T.equal(game.state.menu.at, 1, "the menu's row")
    T.equal(game.state.saved.cpu_level, 1, "the CPU level")
  end)
end

tests["its whole Match has no Sound effects and saves nothing, and its result shows for 2 seconds before the title"] = function()
  with_game(function(game)
    local before = Adaptive.new(game.state.saved.adaptive):kept()
    wait_for_attract(game)
    game.sounds = 0 -- the title theme started before, and plays on
    for _ = 1, LONGEST / DT do
      if game.state.session.finished then break end
      T.equal(game.run(DT), "attract")
      local notice = game.state.feedback.notice
      local of_play = notice and (notice.text == "EXTRA SERVE" or notice.text:match("^LOST BALL"))
      T.ok(not notice or of_play or game.state.session.finished, "a notice: " .. (notice and notice.text or ""))
    end
    local points = game.state.session.match:points()
    local winner = points[1] > points[2] and "CYAN" or "ORANGE"
    T.equal(game.state.feedback.notice.text, ("%s WINS  %d - %d"):format(winner, points[1], points[2]))
    T.equal(game.run(1.9), "attract", "while the result shows")
    T.ok(game.state.feedback.notice, "the result went early")
    T.equal(game.run(0.2), "title", "after it")
    T.equal(game.sounds, 0, "sounds")
    T.equal(game.stored, 0, "times something was saved")
    T.equal(game.state.saved.highscore, 40)
    T.equal(game.state.saved.adaptive.skill, before.skill)
    for shot, count in pairs(before.book.shot) do T.equal(game.state.saved.adaptive.book.shot[shot].tries, count.tries, shot) end
  end)
end

return tests
