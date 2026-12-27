-- A Match's rules (ADR-0002): both players' Points, the Serves left, who the next Serve goes to
-- and who won. Players are 1 (cyan) and 2 (orange).

---@class Match
---@field serves_left integer
---@field serve_to integer  the player the next Serve goes towards
---@field winner? integer   once the Match is over
---@field private earned integer[] each player's Points
local Match = {}
Match.__index = Match

Match.POINTS_PER_RETURN, Match.ACE_BONUS, Match.SERVES = 10, 50, 9
Match.POINTS_AFTER_OWN_MISS = Match.POINTS_PER_RETURN // 2 -- per Return, for the player who missed

function Match.new()
  return setmetatable({ serves_left = Match.SERVES, serve_to = 1, earned = { 0, 0 } }, Match)
end

-- Both players' Points, in a list of the caller's own.
function Match:points()
  return { self.earned[1], self.earned[2] }
end

-- Whether the next Serve is an Extra Serve.
function Match:is_extra_serve()
  return self.serves_left == 0 and not self.winner
end

-- The Ball left the Court past player `past`, after `returns` Returns by each player in that
-- Rally. No Return at all is an Ace: the opponent earns the bonus and the Serve is taken again.
-- Otherwise it's a Miss: the full rate per Return to the opponent, half to `past`, and one of the
-- Serves left used up. The next Serve goes towards `past`. Returns whether it was an `ace` and
-- what each player `earned`.
---@param past integer
---@param returns integer[]
function Match:ball_left(past, returns)
  assert(not self.winner, "the Match is over")
  local other, earned = 3 - past, { 0, 0 }
  local ace = returns[1] + returns[2] == 0
  if ace then
    earned[other] = Match.ACE_BONUS
  else
    earned[other] = Match.POINTS_PER_RETURN * returns[other]
    earned[past] = Match.POINTS_AFTER_OWN_MISS * returns[past]
    self.serves_left = math.max(0, self.serves_left - 1)
  end
  local points = self.earned
  points[1], points[2] = points[1] + earned[1], points[2] + earned[2]
  self.serve_to = past
  if self.serves_left == 0 and points[1] ~= points[2] then self.winner = points[1] > points[2] and 1 or 2 end
  return { ace = ace, earned = earned }
end

return Match
