-- The Music, and the one place that decides what plays when: the title theme on the title screen, the
-- screens it opens and Attract mode, and the Match's from its Opening until it finishes. The
-- Playground and the end screen have none. Both are on Nekomata's Music bus, so the pause menu's Music
-- slider sets their volume and pausing pauses them.

local MATCH = require("songs.rally")
local TITLE = require("songs.title")

local Music = {}

local TITLE_SCENES = { title = true, help = true, leaderboard = true, achievements = true, attract = true } -- by scene

-- The song that plays and its handle, or nil. Stopping a song ends its handle, so each start
-- compiles anew. They aren't in `State`, because a live reload or a reset stops every song too: this
-- file runs again then, forgets them, and the next frame starts the song.
local playing, handle

local function wanted(state)
  if TITLE_SCENES[state.scene] then return TITLE end
  if state.scene == "play" and state.setup.kind == "match" then return MATCH end
end

-- Once a frame, after the scenes: starts the scene's song from its top, and stops any other.
function Music.update(state)
  local song_wanted = wanted(state)
  if song_wanted == playing then return end
  if playing then song.stop(handle) end
  playing, handle = song_wanted, nil
  if playing then
    handle = song.compile(playing)
    song.play(handle)
  end
end

return Music
