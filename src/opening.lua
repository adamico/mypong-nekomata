-- The Opening's rules: when the Serves left, the Paddles and the Ball begin to arrive, and when
-- each is in its place. The Paddles can't move until they are. The drawing asks it how long each
-- has been arriving.

local Match = require("src.match")

---@class Opening
---@field private time number seconds since it began
---@field private serves boolean whether the Serves left arrive in it
local Opening = {}
Opening.__index = Opening

-- How long each takes: a Serve left pops up, a Paddle pops up as a ball and then grows, and the
-- Ball pops up.
Opening.SERVE_POP, Opening.PADDLE_POP, Opening.PADDLE_GROW, Opening.BALL_POP = 0.22, 0.2, 0.38, 0.3

local FIRST_SERVE_AT, SERVE_GAP = 0.15, 0.08
local SERVES_IN = FIRST_SERVE_AT + (Match.SERVES - 1) * SERVE_GAP + Opening.SERVE_POP
-- Added up in the Omarchy version's order, for the same last digits (ADR-0023).
local PADDLES_AT = FIRST_SERVE_AT + Match.SERVES * SERVE_GAP + 0.15
local PADDLES_ONLY_FROM = PADDLES_AT - 0.1 -- where it begins without them
local PADDLES_IN = PADDLES_AT + Opening.PADDLE_POP + Opening.PADDLE_GROW
local BALL_AT = PADDLES_IN + 0.12
local BALL_IN = BALL_AT + Opening.BALL_POP

local ARRIVALS = {
  { type = "serves_in", at = SERVES_IN },
  { type = "paddles_in", at = PADDLES_IN },
  { type = "ball_in", at = BALL_IN },
}

-- With no `serves` (the Playground) it begins just before the Paddles arrive.
---@param options { serves: boolean }
function Opening.new(options)
  return setmetatable({ time = options.serves and 0 or PADDLES_ONLY_FROM, serves = options.serves }, Opening)
end

-- One step of `dt`; adds an event for what has just arrived, with `ball` when it's that one.
function Opening:step(dt, events, ball)
  local before = self.time
  self.time = math.min(BALL_IN, before + dt)
  for _, arrival in ipairs(ARRIVALS) do
    local arrives = arrival.type ~= "serves_in" or self.serves
    if arrives and before < arrival.at and self.time >= arrival.at then
      table.insert(events, { type = arrival.type, ball = arrival.type == "ball_in" and ball or nil })
    end
  end
end

function Opening:is_over()
  return self.time >= BALL_IN
end

function Opening:left()
  return BALL_IN - self.time
end

function Opening:paddles_are_in()
  return self.time >= PADDLES_IN
end

-- Seconds since each began to arrive, below 0 before it does: the `n`th of the Serves left, the
-- Paddles and the Ball.
function Opening:since_serve(n)
  return self.time - (FIRST_SERVE_AT + (n - 1) * SERVE_GAP)
end

function Opening:since_paddles()
  return self.time - PADDLES_AT
end

function Opening:since_ball()
  return self.time - BALL_AT
end

return Opening
