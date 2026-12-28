-- What the game does with the leaderboard library, against a stand-in for its server: what it posts, when it may
-- connect, and what it keeps between visits. The library's own tests are in Nekomata's repository.

local Leaderboard = require("libraries.leaderboard")
local Network = require("tests.network")
local Online = require("src.online")
local T = require("tests.support")

local tests = {}

local ID = ("0123456789abcdef"):rep(2)
local LIST = "list\nentry\t1\tNEK\t900\nentry\t2\tOMA\t650"

local function posting()
  return { leaderboard = { player = { posting = true, letters = "OMA", id = ID } } }
end

-- What version 1.1.0 saved for a player who posts, with `more` about them.
local function saved_by_1_1_0(more, unposted)
  local identity = { posting = true, letters = "OMA", id = ID }
  for name, value in pairs(more or {}) do identity[name] = value end
  return { highscore = 650, identity = identity, unposted = unposted or { points = 0, seconds = 0 } }
end

local function finish_match(game, points, seconds)
  Leaderboard.post(game.state.online, { score = points, seconds = seconds or 240 })
end

local function has_asked(game, wanted)
  local connection = game.connections[#game.connections]
  for field, value in pairs(wanted) do
    T.ok(connection:asked(field, value), field .. " should be " .. value .. " in " .. (connection.sent[#connection.sent] or "nothing"))
  end
end

tests["nothing goes out before the player signs, and then their best Points go to mypong's list"] = function()
  Network.with(nil, function(game)
    finish_match(game, 500, 200)
    finish_match(game, 400)
    game.step(60)
    T.equal(#game.connections, 0)
    Leaderboard.sign(game.state.online, "NEK")
    game.step()
    T.equal(game.connections[1].url, "wss://leaderboard.nekomata-engine.workers.dev/com.kc00l.mypong")
    game.open()
    has_asked(game, { type = '"post"', letters = '"NEK"', score = "500", seconds = "200", wave = "1", rules = "1" })
  end)
end

tests["during a Session it starts no connection, and once it's over it does"] = function()
  for _, scene in ipairs({ "play", "attract" }) do
    Network.with(posting(), function(game)
      game.state.scene = scene
      finish_match(game, 300)
      game.step(60)
      T.equal(#game.connections, 0, scene)
      game.state.scene = "match_end"
      game.step()
      T.equal(#game.connections, 1, "after " .. scene)
    end)
  end
end

tests["who the player is and the Points that wait are kept for the next visit"] = function()
  local kept
  Network.with(nil, function(game)
    Leaderboard.sign(game.state.online, "NEK")
    finish_match(game, 650)
    game.step()
    T.equal(game.stored, 1, "times saved")
    kept = game.state.saved
  end)
  Network.with(kept, function(game)
    T.equal(game.state.online.player.id, kept.leaderboard.player.id)
    game.step()
    game.open()
    has_asked(game, { type = '"post"', letters = '"NEK"', score = "650", seconds = "240" })
  end)
end

tests["a new visit asks for the top 10 rather than show the last visit's"] = function()
  local kept
  Network.with(nil, function(game)
    Leaderboard.want_list(game.state.online)
    game.step()
    game.open()
    game.answer(LIST)
    T.equal(#game.state.online.list.entries, 2)
    kept = game.state.saved
  end)
  Network.with(kept, function(game) T.equal(game.state.online.list, nil) end)
end

tests["a player who signed in 1.1.0 stays signed, and the Points that waited go out under rules version 1"] = function()
  Network.with(saved_by_1_1_0(nil, { points = 650, seconds = 200 }), function(game)
    T.equal(game.state.saved.leaderboard.player.letters, "OMA", "the letters the title shows")
    game.step()
    game.open()
    has_asked(game, {
      type = '"post"', player = '"' .. ID .. '"', letters = '"OMA"', score = "650", seconds = "200", rules = "1",
    })
  end)
end

tests["what the server had yet to hear in 1.1.0 still goes out"] = function()
  Network.with(saved_by_1_1_0({ waiting = "letters" }), function(game)
    game.step()
    game.open()
    has_asked(game, { type = '"letters"', letters = '"OMA"', player = '"' .. ID .. '"' })
  end)
  Network.with(saved_by_1_1_0({ posting = false, waiting = "remove" }), function(game)
    game.step()
    game.open()
    has_asked(game, { type = '"remove"', player = '"' .. ID .. '"' })
  end)
end

tests["letters refused in 1.1.0 stay refused, and the Points wait for others"] = function()
  Network.with(saved_by_1_1_0({ refused = "OMA" }, { points = 650, seconds = 200 }), function(game)
    T.ok(Leaderboard.needs_letters(game.state.online), "it should ask for other letters")
    game.step(60)
    T.equal(#game.connections, 0)
    T.equal(game.state.online.unsent.score, 650)
  end)
end

tests["damaged data from 1.1.0 posts nothing, and the rest is kept"] = function()
  for _, damaged in ipairs({ "junk", 5, { posting = true }, { posting = true, id = ID, letters = "nek", refused = 3 } }) do
    Network.with({ highscore = 235, identity = damaged, unposted = damaged }, function(game)
      T.equal(game.state.saved.highscore, 235)
      game.step(60)
      T.equal(#game.connections, 0)
    end)
  end
end

tests["Points left from another rules version aren't posted, nor are those of 1.1.0 once the rules have changed"] = function()
  local next_rules = {}
  for name, value in pairs(Online.SETTINGS) do next_rules[name] = value end
  next_rules.rules = 2
  local left = posting()
  left.leaderboard.unsent = { score = 650, seconds = 200, rules = 1 }
  Leaderboard.setup(next_rules)
  local ok, message = pcall(function()
    for _, raw in ipairs({ left, saved_by_1_1_0(nil, { points = 650, seconds = 200 }) }) do
      Network.with(raw, function(game)
        T.equal(game.state.online.player.letters, "OMA")
        game.step(60)
        T.equal(#game.connections, 0)
      end)
    end
  end)
  Leaderboard.setup(Online.SETTINGS)
  if not ok then error(message, 0) end
end

return tests
