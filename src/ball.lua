-- A Ball: where it is and how it flies, its Fire look or a Block's slowness, who last returned it, and the
-- Paddles it's against. What the Balls in play share is the Rally's (src/rally.lua).

---@class Ball
---@field x number
---@field z number
---@field vx number
---@field vz number
---@field prev_x number where it was at the start of the last step: the drawing blends from here
---@field prev_z number
---@field smashed boolean it flies with the Fire look
---@field blocked boolean it flies slowed by a Block
---@field returned_by? integer the last player to return it: none since the Serve, or since an end Wall
---@field saved_by? integer the player whose Shield sent it back: it flies through their Paddle until the next Return
---@field catch? Catch the Catch it's held in (src/catch.lua): it doesn't fly until it's let go of
---@field touching table<Paddle, boolean|"grown"> the Paddles it's against, so a Side touch counts once: "grown" for one
--- that grew over it, which it flies through until it's clear
local Ball = {}
Ball.__index = Ball

-- One at the centre, still, unless `at` says where it is and how it flies.
---@param at? { x?: number, z?: number, vx?: number, vz?: number }
function Ball.new(at)
  at = at or {}
  local x, z = at.x or 0, at.z or 0
  return setmetatable({
    x = x, z = z, vx = at.vx or 0, vz = at.vz or 0, prev_x = x, prev_z = z, smashed = false, blocked = false, touching = {},
  }, Ball)
end

-- Keeps where it is now as where it was, at the start of a step.
function Ball:hold()
  self.prev_x, self.prev_z = self.x, self.z
end

-- Whether it's held in a Catch on `paddle`.
---@param paddle Paddle
function Ball:is_held_by(paddle)
  return self.catch ~= nil and self.catch.paddle == paddle
end

-- Ends the Fire look or a Block's slowness, as at any touch.
function Ball:end_look()
  self.smashed, self.blocked = false, false
end

return Ball
