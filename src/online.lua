-- mypong's side of the online leaderboard (ADR-0022): its settings, when it may connect, and what's kept of it
-- between visits. The leaderboard library does the rest, and it alone opens a connection. Its state is `State.online`.
--
-- libraries/leaderboard.lua is a copy of the file in Nekomata's repository: change it there, never here.
-- https://github.com/nekomata-engine/nekomata/tree/main/site/community/libraries/leaderboard

local Leaderboard = require("libraries.leaderboard")

local Online = {}

---@type Leaderboard.Settings
Online.SETTINGS = {
  server = "wss://leaderboard.nekomata-engine.workers.dev",
  game_id = "com.kc00l.mypong", -- as in main.lua and the server's src/games.js
  rules = 1, -- raise it, there first, when Points are earned another way: each has a list of its own
}
Leaderboard.setup(Online.SETTINGS) -- out here, not in `_init`: a live reload forgets it, and runs this again

-- A Session never starts a connection.
local OFFLINE_IN = { play = true, attract = true } -- by scene

-- What version 1.1.0 kept, as the library keeps it. It had one rules version, and saved it nowhere.
local function from_1_1_0(found)
  local identity = type(found.identity) == "table" and found.identity or {}
  local unposted = type(found.unposted) == "table" and found.unposted or {}
  return {
    player = {
      posting = identity.posting, letters = identity.letters, id = identity.id, waiting = identity.waiting,
      refused = { identity.refused },
    },
    unsent = { score = unposted.points, seconds = unposted.seconds, rules = 1 },
  }
end

-- What to save of `online`. The top 10 isn't: each visit asks for it again.
local function to_save(online)
  local kept = Leaderboard.to_save(online)
  kept.list = nil
  return kept
end

-- The entry of the saved data, from everything `found` there. What's damaged in it is dropped.
---@param found table
---@return table
function Online.read_saved(found)
  return to_save(Leaderboard.new(found.leaderboard or from_1_1_0(found)))
end

---@param saved Saved
---@return Leaderboard.Board
function Online.new(saved)
  return Leaderboard.new(saved.leaderboard)
end

-- One frame. It puts what's new in `state.saved`, and returns whether that's to be stored.
---@return boolean
function Online.update(state, dt)
  local changed = Leaderboard.update(state.online, dt, not OFFLINE_IN[state.scene])
  if changed then state.saved.leaderboard = to_save(state.online) end
  return changed
end

-- The saved data was cleared: starts again from `state.saved`, and hears no more of what was asked before.
function Online.start_afresh(state)
  if state.online.connection then state.online.connection:close() end
  state.online = Online.new(state.saved)
end

return Online
