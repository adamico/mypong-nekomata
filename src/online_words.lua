-- What the end screen says of the online leaderboard.

local Controls = require("src.controls")
local Leaderboard = require("libraries.leaderboard")

local OnlineWords = {}

-- What to say of the online leaderboard: the player's place there, or what's in the way. Nil when the Points
-- don't count there.
---@return (string|string[])[]? items for `Prompt.draw`
function OnlineWords.after_match(state)
  local online = state.online
  local key = Controls.prompt_or_key(state.devices, "leaderboard")
  if not state.result.highscore then return nil end
  if not online.player.posting then
    return state.result.highscore > 0 and { key, "post your Points online" } or nil
  elseif Leaderboard.needs_letters(online) then
    return { key, "your letters are refused: pick others" }
  elseif online.posted then
    local best = online.posted.score > state.result.highscore and (", with %d Points"):format(online.posted.score) or ""
    return { ("Online rank %d%s  "):format(online.posted.rank, best), key, "top 10" }
  elseif online.unsent then
    return { online.phase == "idle" and "Can't post online now: it will go out later" or "Posting online..." }
  end
  return { key, "online top 10" }
end

return OnlineWords
