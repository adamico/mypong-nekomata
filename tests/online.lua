-- What's posted on the online leaderboard and when, against a stand-in for its server.

local Network = require("tests.network")
local Online = require("src.online")
local Saved = require("src.saved")
local T = require("tests.support")

local tests = {}

local ID = ("0123456789abcdef"):rep(2)
local LIST = "list\nentry\t1\tNEK\t900\nentry\t2\tOMA\t650"

local function posting(more)
  local identity = { posting = true, letters = "OMA", id = ID }
  for name, value in pairs(more or {}) do identity[name] = value end
  return { identity = identity }
end

local function finish_match(game, points, seconds)
  Online.match_finished(game.state.online, game.state.saved, points, seconds or 240)
end

tests["nothing goes out before the player agrees, and their best Points since then go out once they do"] = function()
  Network.with(nil, function(game)
    finish_match(game, 300)
    finish_match(game, 500, 200)
    finish_match(game, 400)
    game.step(60)
    T.equal(#game.connections, 0)
    Online.sign(game.state.online, game.state.saved, "NEK")
    game.step()
    T.equal(game.connections[1].url, "wss://leaderboard.nekomata-engine.workers.dev/com.kc00l.mypong")
    game.open()
    for field, value in pairs({ type = '"post"', letters = '"NEK"', score = "500", seconds = "200", wave = "1", rules = "1" }) do
      T.ok(game.connections[1]:asked(field, value), field .. " should be " .. value .. " in " .. game.connections[1].sent[1])
    end
  end)
end

tests["a Match's Points go out at once, and the answer tells the player's rank"] = function()
  Network.with(posting(), function(game)
    finish_match(game, 650)
    game.step()
    game.open()
    game.answer(LIST .. "\nown\t2\t650")
    T.equal(game.state.online.posted.rank, 2)
    T.equal(game.state.saved.unposted.points, 0, "still to be sent")
    T.equal(#game.connections[1].sent, 1)
    T.ok(game.connections[1].closing, "it ends once there's nothing more to say")
    game.hang_up()
    finish_match(game, 100)
    T.equal(game.state.online.posted, nil, "the last Match's rank")
    game.step()
    T.equal(#game.connections, 2, "it doesn't wait for the rest")
  end)
end

tests["the Points stay for later when the server can't be reached, says nothing, or is too busy"] = function()
  for how, fail in pairs({
    unreachable = function(game) game.hang_up() end,
    silent = function(game)
      game.open()
      game.step(20)
      game.hang_up()
    end,
    busy = function(game)
      game.open()
      game.answer("refused\ttoo-often")
      game.hang_up()
    end,
    ["not the server"] = function(game)
      game.open()
      game.answer("<html>")
      game.hang_up()
    end,
  }) do
    Network.with(posting(), function(game)
      finish_match(game, 650)
      game.step()
      fail(game)
      T.equal(game.state.saved.unposted.points, 650, how)
      game.step(25)
      T.equal(#game.connections, 1, how .. ": it rests first")
      game.step(10)
      T.equal(#game.connections, 2, how .. ": then it tries again")
    end)
  end
end

tests["Points refused for good aren't sent again"] = function()
  Network.with(posting(), function(game)
    finish_match(game, 99999)
    game.step()
    game.open()
    game.answer("refused\ttoo-high")
    game.hang_up()
    game.step(60)
    T.equal(#game.connections, 1)
    T.equal(game.state.saved.unposted.points, 0)
  end)
end

tests["refused letters keep the Points until the player picks others"] = function()
  Network.with(posting(), function(game)
    finish_match(game, 650)
    game.step()
    game.open()
    game.answer("refused\tletters")
    game.hang_up()
    game.step(60)
    T.equal(#game.connections, 1, "connections")
    Online.sign(game.state.online, game.state.saved, "NEK")
    game.step()
    game.open()
    T.ok(game.connections[2]:asked("letters", '"NEK"') and game.connections[2]:asked("score", "650"), game.connections[2].sent[1])
  end)
end

tests["other letters reach the server"] = function()
  Network.with(posting(), function(game)
    Online.sign(game.state.online, game.state.saved, "NEK")
    game.step()
    game.open()
    T.ok(game.connections[1]:asked("type", '"letters"') and game.connections[1]:asked("letters", '"NEK"'))
    game.answer(LIST)
    T.equal(game.state.saved.identity.waiting, nil)
  end)
end

tests["stopping removes the entry, before anything else and until the server says it's gone"] = function()
  Network.with(posting(), function(game)
    finish_match(game, 650)
    Online.leave(game.state.online, game.state.saved)
    T.equal(game.state.saved.unposted.points, 0)
    game.step()
    game.open()
    T.ok(game.connections[1]:asked("type", '"remove"'))
    game.answer(LIST) -- without the line that says so
    game.hang_up()
    T.equal(game.state.saved.identity.waiting, "remove")
    Online.sign(game.state.online, game.state.saved, "NEK")
    finish_match(game, 700)
    game.step()
    game.open()
    T.ok(game.connections[2]:asked("type", '"remove"'), "the removal goes first")
    game.answer(LIST .. "\nremoved")
    T.ok(game.connections[2]:asked("type", '"post"'), "then the new Points")
  end)
end

tests["better Points than the ones on their way stay to be sent"] = function()
  Network.with(posting(), function(game)
    finish_match(game, 300)
    game.step()
    game.open()
    finish_match(game, 500)
    game.answer(LIST .. "\nown\t3\t300")
    T.ok(game.connections[1]:asked("score", "500"), game.connections[1].sent[2])
  end)
end

tests["an answer that comes after the save data was cleared changes nothing"] = function()
  Network.with(posting(), function(game)
    finish_match(game, 300)
    game.step()
    game.open()
    game.state.saved = Saved.from(nil)
    game.answer(LIST .. "\nown\t3\t300")
    T.equal(game.stored, 1, "times saved")
    T.equal(Online.own(game.state.online, game.state.saved), nil)
  end)
end

tests["during a Session it starts no connection"] = function()
  Network.with(posting(), function(game)
    game.may_connect = false
    finish_match(game, 300)
    game.step(60)
    T.equal(#game.connections, 0)
  end)
end

tests["the top 10 is read whatever else the answer holds, and asked for again after a rest"] = function()
  Network.with(nil, function(game)
    local online = game.state.online
    local function show(seconds)
      for _ = 1, seconds * 60 do
        Online.want_list(online)
        game.step()
      end
    end
    show(1)
    game.open()
    T.ok(not game.connections[1]:asked("player", '"'), "someone who doesn't post stays unknown")
    game.answer(LIST .. "\nentry\tone\tBAD\t5\nentry\t3\tbad\t5\nnews\thello")
    game.hang_up()
    T.same_list(T.pluck(online.board.entries, "letters"), { "NEK", "OMA" })
    T.equal(online.board.entries[2].points, 650)
    show(29)
    T.equal(#game.connections, 1)
    show(2)
    T.equal(#game.connections, 2)
  end)
end

return tests
