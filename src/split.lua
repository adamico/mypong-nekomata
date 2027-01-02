-- The Split's rule: the Ball that collected it becomes two, both flying on at the collector's opponent.

local Ball = require("src.ball")

-- The least either Ball flies up or down, for its speed across the Court: 10 degrees, so that the two are 20 apart.
local LEAST_SLOPE = math.tan(math.rad(10))

-- Splits `ball` for `player`, and reports it as a `split`. The second Ball is the first one again, mirrored up or down: same
-- place, speed across the Court (ADR-0011) and look. One its opponent's Shield sent back is turned round, or the
-- Split would be their advantage, and their Paddle can return it again.
---@param session Session
---@param player integer
---@param ball Ball
---@param events table[]
return function(session, player, ball, events)
  local across = math.abs(ball.vx)
  local up_or_down = ball.vz < 0 and -1 or 1
  ball.vx = player == 1 and across or -across
  ball.vz = up_or_down * math.max(math.abs(ball.vz), across * LEAST_SLOPE)
  ball.saved_by = nil
  local second = Ball.new({ x = ball.x, z = ball.z, vx = ball.vx, vz = -ball.vz })
  second.prev_x, second.prev_z = ball.prev_x, ball.prev_z
  second.smashed, second.blocked, second.returned_by = ball.smashed, ball.blocked, player
  table.insert(session.balls, second)
  table.insert(events, { type = "split", ball = ball, second = second, player = player })
end
