-- The last Return of each Ball of a Rally, from the Session's events: a Ball itself forgets how it was returned. It's for the
-- Achievements that ask how a Rally was won (src/achievement_rules.lua).

---@class LastReturns.Return
---@field player integer who made it
---@field kind "plain"|"smash"|"block"|"side_touch" any touch of a Paddle's side is the last, as the Adaptive CPU level
--- counts it as a Ricochet
---@field of_smash boolean  the Ball still had its Fire look as the Paddle met it

---@class LastReturns
---@field private last table<Ball, LastReturns.Return>
---@field private burning table<Ball, boolean> those with the Fire look
local LastReturns = {}
LastReturns.__index = LastReturns

function LastReturns.new()
  return setmetatable({ last = {}, burning = {} }, LastReturns)
end

local function returned(returns, event, kind)
  returns.last[event.ball] = { player = event.paddle.player, kind = kind, of_smash = returns.burning[event.ball] == true }
  returns.burning[event.ball] = kind == "smash"
end

local function put_out(returns, event) returns.burning[event.ball] = false end

-- What each type of event changes.
local TAKES_IN = {
  served = function(returns) returns.last, returns.burning = {}, {} end,
  ["return"] = function(returns, event) returned(returns, event, event.kind) end,
  side_touch = function(returns, event)
    if event.first then returned(returns, event, "side_touch") end
  end,
  catch = put_out,
  shield_save = put_out,
  split = function(returns, event)
    for _, each in ipairs({ returns.last, returns.burning }) do each[event.second] = each[event.ball] end
  end,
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
