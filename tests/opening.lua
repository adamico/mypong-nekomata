-- The Opening's own clock: what arrives, when, and how long the drawing is told it has been arriving. The times are
-- the Omarchy version's. What the Session does with it is in tests/session.lua.

local Opening = require("src.opening")
local T = require("tests.support")

local DT = T.DT

local tests = {}

-- Steps an Opening to its end. Returns the types of its events in order, when each came, and how long it took.
local function play_out(opening)
  local seen, at, t = {}, {}, 0
  while not opening:is_over() do
    t = t + DT
    local events = {}
    opening:step(DT, events)
    for _, event in ipairs(events) do
      table.insert(seen, event.type)
      at[event.type] = t
    end
    T.ok(t < 5, "it never ends")
  end
  return seen, at, t
end

tests["in a Match the Serves left arrive, then the Paddles, then the Ball, in about 2 seconds"] = function()
  local seen, at, lasts = play_out(Opening.new({ serves = true }))
  T.same_list(seen, { "serves_in", "paddles_in", "ball_in" })
  T.near(at.serves_in, 1.01, 2 * DT)
  T.near(at.paddles_in, 1.6, 2 * DT)
  T.near(lasts, 2.02, 2 * DT)
end

tests["the Playground's has no Serves left, and begins just before the Paddles"] = function()
  local opening = Opening.new({ serves = false })
  T.near(opening:since_paddles(), -0.1, 1e-9)
  T.near(opening:left(), 1.1, 1e-9)
  local seen, _, lasts = play_out(opening)
  T.same_list(seen, { "paddles_in", "ball_in" })
  T.near(lasts, 1.1, 2 * DT)
end

tests["each Serve left begins to arrive 0.08 seconds after the one before"] = function()
  local opening = Opening.new({ serves = true })
  T.near(opening:since_serve(1), -0.15, 1e-9)
  T.near(opening:since_serve(9), -0.79, 1e-9)
  for _ = 1, 0.2 / DT do opening:step(DT, {}) end
  T.near(opening:since_serve(1), 0.05, 1e-9)
  T.near(opening:since_serve(2), -0.03, 1e-9)
end

tests["once over it stays over, and tells of nothing more"] = function()
  local opening, events = Opening.new({ serves = true }), {}
  play_out(opening)
  opening:step(DT, events)
  T.equal(#events, 0)
  T.equal(opening:left(), 0)
  T.ok(opening:is_over() and opening:paddles_are_in())
end

return tests
