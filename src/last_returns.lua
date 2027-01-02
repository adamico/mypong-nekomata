-- The last Return of each Ball of a Rally, from the Session's events: a Ball itself forgets how it was returned. It's for the
-- Achievements that ask how a Rally was won (src/achievement_rules.lua).

---@class LastReturns.Return
---@field player integer who made it
---@field kind "plain"|"smash"|"block"|"side_touch" any touch of a Paddle's side is the last, as the Adaptive CPU level
--- counts it as a Ricochet

---@class LastReturns
---@field private last table<Ball, LastReturns.Return>
local LastReturns = {}
LastReturns.__index = LastReturns

function LastReturns.new()
  return setmetatable({ last = {} }, LastReturns)
end

local function returned(returns, event, kind)
  returns.last[event.ball] = { player = event.paddle.player, kind = kind }
end

-- What each type of event changes.
local TAKES_IN = {
  served = function(returns) returns.last = {} end,
  ["return"] = function(returns, event) returned(returns, event, event.kind) end,
  side_touch = function(returns, event)
    if event.first then returned(returns, event, "side_touch") end
  end,
  split = function(returns, event) returns.last[event.second] = returns.last[event.ball] end,
}

-- Takes in one event of the Session's.
function LastReturns:react(event)
  local take_in = TAKES_IN[event.type]
  if take_in then take_in(self, event) end
end

-- The Return that won `player` the Rally that `miss` ends: the last one of the Ball that left. Nil if they lost it, or if
-- the other player was the last to return that Ball, as after a Shield save.
---@param miss table the event
---@param player integer
---@return LastReturns.Return?
function LastReturns:winning(miss, player)
  local last = self.last[miss.ball]
  return miss.player ~= player and last and last.player == player and last or nil
end

return LastReturns
