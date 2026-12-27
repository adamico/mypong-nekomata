-- What the end screen says of the online leaderboard.

local Controls = require("src.controls")
local Identity = require("src.identity")

local OnlineWords = {}

-- What to say of the online leaderboard: the player's place there, or what's in the way. Nil when the Points
-- don't count there.
---@return (string|string[])[]? items for `Prompt.draw`
function OnlineWords.after_match(state)
  local online, saved = state.online, state.saved
  local key = Controls.prompt_or_key(state.devices, "leaderboard")
  if not state.result.highscore then return nil end
  if not saved.identity.posting then
    return state.result.highscore > 0 and { key, "post your Points online" } or nil
  elseif Identity.has_refused_letters(saved.identity) then
    return { key, "your letters are refused: pick others" }
  elseif online.posted then
    local best = online.posted.points > state.result.highscore and (", with %d Points"):format(online.posted.points) or ""
    return { ("Online rank %d%s  "):format(online.posted.rank, best), key, "top 10" }
  elseif saved.unposted.points > 0 then
    return { online.phase == "idle" and "Can't post online now: it will go out later" or "Posting online..." }
  end
  return { key, "online top 10" }
end

return OnlineWords
