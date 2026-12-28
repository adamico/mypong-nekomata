-- The online leaderboard's screen, and what the end screen says of it.

local Activity = require("src.activity")
local Devices = require("src.devices")
local Effects = require("sounds.effects")
local Network = require("tests.network")
local OnlineWords = require("src.online_words")
local Scenes = require("src.scenes")
local T = require("tests.support")

local tests = {}

-- Runs `play(state, press)` on the screen, come to from the title. `press` is one frame with a key just pressed.
local function on_screen(raw, play)
  Network.with(raw, function(game)
    local state, real = game.state, input
    state.devices, state.activity = Devices.new(), Activity.new()
    state.scene = nil -- none has been entered yet
    Scenes:change(state, "title")
    Scenes:change(state, "leaderboard")
    play(state, function(key)
      local function is_down(code) return code == real[key] end
      input = setmetatable({ key_held = is_down, key_pressed = is_down }, { __index = real })
      local ok, message = pcall(function() Scenes:update(state, 1 / 60) end)
      input = real
      if not ok then error(message, 0) end
    end)
  end)
end

local function sign(press)
  for _ = 1, 5 do press("KEY_SPACE") end -- the row, three letters and OK
end

tests["a player signs, posts from then on, and can stop"] = function()
  on_screen(nil, function(state, press)
    press("KEY_SPACE")
    press("KEY_UP")
    T.ok(not state.online.player.posting, "before OK")
    for _ = 1, 4 do press("KEY_SPACE") end
    T.equal(state.online.player.posting, true)
    T.equal(state.online.player.letters, "BAA")
    press("KEY_UP") -- from Back
    press("KEY_SPACE")
    T.equal(state.online.player.posting, false)
    T.equal(state.online.player.waiting, "remove")
  end)
end

tests["X leaves the letters as they were, then the screen"] = function()
  on_screen(nil, function(state, press)
    press("KEY_SPACE")
    press("KEY_X")
    T.equal(state.scene, "leaderboard")
    T.ok(not state.online.player.posting, "nothing was signed")
    press("KEY_X")
    T.equal(state.scene, "title")
  end)
end

tests["letters the server refused can't be confirmed again"] = function()
  on_screen({ leaderboard = { player = { refused = { "AAA" } } } }, function(state, press)
    sign(press)
    T.ok(not state.online.player.posting, "nothing was signed")
    T.ok(state.leaderboard.picker, "it still asks")
  end)
end

tests["each press that does something is heard, and one that's refused isn't"] = function()
  local real, heard = Effects.play, {}
  Effects.play = function(key) table.insert(heard, key) end
  local ok, message = pcall(on_screen, { leaderboard = { player = { refused = { "AAA" } } } }, function(_, press)
    for _, key in ipairs({ "KEY_DOWN", "KEY_UP", "KEY_SPACE", "KEY_LEFT", "KEY_UP", "KEY_DOWN" }) do press(key) end
    for _ = 1, 4 do press("KEY_SPACE") end -- the letters, then OK, which is refused
    press("KEY_X")
    press("KEY_X")
  end)
  Effects.play = real
  if not ok then error(message, 0) end
  T.same_list(heard, {
    "menu_move", "menu_move", "menu_confirm", "menu_move", "menu_move",
    "menu_confirm", "menu_confirm", "menu_confirm", "menu_back", "menu_back",
  })
end

local function said(state)
  local words = OnlineWords.after_match(state)
  if not words then return nil end
  for i, item in ipairs(words) do words[i] = type(item) == "table" and "[" .. item[1] .. "]" or item end
  return table.concat(words, " ")
end

tests["the end screen of a one-player Match offers to post, then tells the rank. Other Matches don't"] = function()
  Network.with(nil, function(game)
    local state = game.state
    state.devices, state.result = Devices.new(), { points = { 300, 200 }, winner = 1 }
    T.equal(said(state), nil, "with two players")
    state.result.highscore = 300
    T.equal(said(state), "[L] post your Points online")
    state.online.player = { posting = true, letters = "NEK", refused = {} }
    state.online.unsent, state.online.phase = { score = 300, seconds = 60 }, "asking"
    T.equal(said(state), "Posting online...")
    state.online.phase = "idle"
    T.equal(said(state), "Can't post online now: it will go out later")
    state.online.posted = { rank = 12, score = 650 }
    T.equal(said(state), "Online rank 12, with 650 Points   [L] top 10")
  end)
end

return tests
