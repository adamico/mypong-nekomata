-- The Music, and the one place that decides when it plays: during a Match, from its Opening until
-- it finishes. Attract mode is silent. The song is songs/rally.lua, on Nekomata's Music bus, so
-- the pause menu's Music slider sets its volume and pausing pauses it.

local SONG = require("songs.rally")

local Music = {}

-- The song's handle while it plays. Stopping a song ends its handle, so each Match compiles anew.
-- It isn't in `State`, because a live reload or a reset stops every song too: this file runs
-- again then, forgets the handle, and the next frame starts the song.
local playing

local function wanted(state)
  return state.scene == "play" and state.setup.kind == "match"
end

-- Once a frame, after the scenes: starts the song from its top, or stops it.
function Music.update(state)
  if wanted(state) == (playing ~= nil) then return end
  if playing then
    song.stop(playing)
    playing = nil
  else
    playing = song.compile(SONG)
    song.play(playing)
  end
end

return Music
