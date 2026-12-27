-- Turns frames of any length into rules steps of a fixed length (ADR-0017). It keeps the time
-- left over for the next frame, and each player's input changes until a step has seen them.

---@class Clock
---@field left number                 time not stepped yet
---@field current Paddle.Input[]      each player's input in the last step, its aim brought up to date
---@field waiting Paddle.Input[][]    each player's later changes, which no step has seen
local Clock = {}
Clock.__index = Clock

Clock.STEP = 1 / 120
-- The most a frame is worth, so a hidden window doesn't leap ahead.
Clock.MAX_FRAME = 0.1

function Clock.new()
  return setmetatable({ left = 0, current = {}, waiting = {} }, Clock)
end

local function same_buttons(a, b)
  return a.dir == b.dir and a.fire == b.fire
end

-- Takes a frame's input in: a button that changed waits its turn behind the changes no step has
-- seen, and anything else (a mouse aim) replaces the last one.
local function take_in(clock, player, input)
  if not clock.current[player] then
    clock.current[player], clock.waiting[player] = { dir = 0, fire = false }, {}
  end
  local waiting = clock.waiting[player]
  if not same_buttons(waiting[#waiting] or clock.current[player], input) then
    table.insert(waiting, input)
  elseif #waiting > 0 then
    waiting[#waiting] = input
  else
    clock.current[player] = input
  end
end

-- One frame of `dt` seconds with every player's input read once: calls `step(inputs, STEP)` for
-- each step it's worth.
function Clock:advance(dt, inputs, step)
  for player, input in ipairs(inputs) do take_in(self, player, input) end
  self.left = self.left + math.min(dt, Clock.MAX_FRAME)
  while self.left >= Clock.STEP do
    for player, waiting in ipairs(self.waiting) do
      if waiting[1] then self.current[player] = table.remove(waiting, 1) end
    end
    step(self.current, Clock.STEP)
    self.left = self.left - Clock.STEP
  end
end

-- How far the frame is into the next step, 0 to 1: how much of the last step to draw.
function Clock:blend()
  return self.left / Clock.STEP
end

return Clock
