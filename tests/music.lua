-- When the Music plays, on a stand-in for Nekomata's songs.

local T = require("tests.support")

local tests = {}

-- A fresh Music, run through a list of moments, each a scene and a kind of Session, on a stand-in
-- for `song`. As in Nekomata, stopping a song ends its handle. Returns what it asked for, in order.
local function asked_for(moments)
  local asked, real, loaded = {}, song, package.loaded["src.music"]
  local alive, compiled = {}, 0
  song = {
    compile = function()
      compiled = compiled + 1
      alive[compiled] = true
      return compiled
    end,
    play = function(handle) table.insert(asked, alive[handle] and "play" or "nothing") end,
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

tests["the Music starts with a Match, stops at its end, and starts again with the next"] = function()
  T.equal(asked_for({
    { "play", "match" }, { "play", "match" }, { "match_end", "match" }, { "match_end", "match" }, { "play", "match" },
  }), "play stop play", "what the song was asked")
end

tests["Attract mode is silent"] = function()
  T.equal(asked_for({ { "play", "attract" } }), "", "before a Match")
  T.equal(asked_for({ { "play", "match" }, { "play", "attract" } }), "play stop", "after one")
end

tests["the Music never runs out: its last row goes back to the hook"] = function()
  local rows = require("songs.rally").rows
  T.ok(song.compile(require("songs.rally")), "the song compiles")
  T.ok(rows[2].loop_start, "the loop starts after the intro")
  T.ok(rows[#rows].loop_back, "the last row goes back")
end

return tests
