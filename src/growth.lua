-- How a Paddle grows and shrinks on the screen: the rules change its length at once, and its picture follows within a
-- moment. Each Paddle has a table from `Growth.new`, kept among the looks of src/impact.lua, for src/view.lua to draw with.

local Growth = {}

local RATE = 12 -- how fast what's left runs out: 19 in 20 parts of it in a quarter of a second

---@class Growth
---@field length number  how much longer half the Paddle is than it shows yet, in Court units: below 0 as it shrinks
---@field slide number   how far from where it is it still shows, moved in by a Wall as it grew
---@field half_h? number its half length when last seen
---@field z? number      and its place

---@return Growth
function Growth.new()
  return { length = 0, slide = 0 }
end

-- Takes in `paddle` just after a step.
---@param growth Growth
---@param paddle Paddle
function Growth.follow(growth, paddle)
  if growth.half_h and growth.half_h ~= paddle.half_h then
    growth.length = growth.length + paddle.half_h - growth.half_h
    growth.slide = growth.slide + growth.z - paddle:within_reach(growth.z)
  end
  growth.half_h, growth.z = paddle.half_h, paddle.z
end

-- One frame of `dt`.
---@param growth Growth
function Growth.update(growth, dt)
  local left = math.exp(-RATE * dt)
  growth.length, growth.slide = growth.length * left, growth.slide * left
end

return Growth
