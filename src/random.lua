-- The rules' random numbers: the Omarchy version's generator, so a seed gives the same numbers
-- (ADR-0017). Call one as you would `math.random()`:
--
--   local random = Random.new(1)
--   local n = random() -- from 0 up to 1

---@class Random
---@field private seed integer 32 bits
---@operator call: number
local Random = {}
Random.__index = Random

local BITS = 0xffffffff

---@param seed integer
function Random.new(seed)
  return setmetatable({ seed = seed & BITS }, Random)
end

function Random:__call()
  self.seed = (self.seed + 0x6d2b79f5) & BITS
  local seed = self.seed
  local t = (seed ~ (seed >> 15)) * (seed | 1) & BITS
  t = t ~ (t + ((t ~ (t >> 7)) * (t | 61) & BITS) & BITS)
  return (t ~ (t >> 14)) / 4294967296
end

return Random
