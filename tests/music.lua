-- When the Music plays, on a stand-in for Nekomata's songs.

local T = require("tests.support")

local tests = {}

-- A fresh Music, run through a list of moments, each a scene and a kind of Session, on a stand-in
-- for `song`. As in Nekomata, stopping a song ends its handle. Returns what it asked for, in order,
-- naming the song it plays.
local function asked_for(moments)
  local asked, real, loaded = {}, song, package.loaded["src.music"]
  local names = { [require("songs.rally")] = "match", [require("songs.title")] = "title" }
  local alive, compiled = {}, 0
  song = {
    compile = function(data)
      compiled = compiled + 1
      alive[compiled] = names[data]
      return compiled
    end,
    play = function(handle) table.insert(asked, alive[handle] or "nothing") end,
    stop = function(handle)
      alive[handle] = nil
      table.insert(asked, "stop")
    end,
  }
  package.loaded["src.music"] = nil
  local ok, message = pcall(function()
    local Music = require("src.music")
    for _, moment in ipairs(moments) do
      Music.update({ scene = moment[1], setup = { kind = moment[2] } })
    end
  end)
  song, package.loaded["src.music"] = real, loaded
  if not ok then error(message, 0) end
  return table.concat(asked, " ")
end

tests["the Match's Music starts with a Match, stops at its end, and starts again with the next"] = function()
  T.equal(asked_for({
    { "play", "match" }, { "play", "match" }, { "match_end", "match" }, { "match_end", "match" }, { "play", "match" },
  }), "match stop match", "what the song was asked")
end

tests["the title theme plays on through the screens it opens, and gives way to a Match"] = function()
  T.equal(asked_for({
    { "title" }, { "help" }, { "title" }, { "leaderboard" }, { "title" }, { "achievements" }, { "title" }, { "play", "match" },
  }), "title stop match", "from the title")
  T.equal(asked_for({ { "play", "match" }, { "title" } }), "match stop title", "going back to it during a Match")
end

tests["the title theme plays on through Attract mode, and gives way to a Match started there"] = function()
  T.equal(asked_for({ { "title" }, { "attract", "attract" }, { "title", "attract" } }), "title", "from the title and back")
  T.equal(asked_for({ { "attract", "attract" }, { "play", "match" } }), "title stop match", "to a Match")
end

tests["the Playground has no Music"] = function()
  T.equal(asked_for({ { "title" }, { "play", "playground" } }), "title stop", "from the title")
end

tests["the Music never runs out: each song's last row goes back"] = function()
  for name, loop_start in pairs({ rally = 2, title = 1 }) do
    local data = require("songs." .. name)
    T.ok(song.compile(data), name .. " compiles")
    T.ok(data.rows[loop_start].loop_start, name .. "'s loop starts where it should")
    T.ok(data.rows[#data.rows].loop_back, name .. "'s last row goes back")
  end
end

return tests
