-- Sparks: short-lived bits of light thrown from a point of the Court. They only decorate, and
-- their random numbers are Lua's own, never the Session's. Their state is a plain list, kept in
-- `State`.

local View = require("src.view")

local Sparks = {}

Sparks.MOST = 220 -- at once: past it the oldest make way

local DRAG = 5 -- how quickly they slow, a second
local STREAK = 0.022 -- how many seconds of its flight a spark draws behind it
local FADE = 0.4 -- the share of its life a spark fades over

---@class Sparks.Burst
---@field x number         where on the Court
---@field z number
---@field count integer
---@field colours integer[] picked from at random
---@field speed number      the fastest one's, in Court units a second
---@field life number       the longest one's, in seconds
---@field towards? number   the angle they're thrown at: 0 to the right, a quarter turn is down
---@field spread? number    how far either side of it, all round when absent
---@field drift_x? number   added to each one's speed
---@field drift_z? number

---@param burst Sparks.Burst
function Sparks.throw(sparks, burst)
  local colours, spread = burst.colours, burst.spread or math.pi
  for _ = 1, burst.count do
    if #sparks >= Sparks.MOST then table.remove(sparks, 1) end
    local angle = (burst.towards or 0) + (math.random() * 2 - 1) * spread
    local speed, life = burst.speed * (0.25 + 0.75 * math.random()), burst.life * (0.4 + 0.6 * math.random())
    table.insert(sparks, {
      x = burst.x, z = burst.z, colour = colours[math.random(#colours)], left = life, life = life,
      vx = math.cos(angle) * speed + (burst.drift_x or 0), vz = math.sin(angle) * speed + (burst.drift_z or 0),
    })
  end
end

-- One frame of `dt`.
function Sparks.update(sparks, dt)
  local slowed, kept = math.exp(-DRAG * dt), 0
  for i = 1, #sparks do
    local spark = sparks[i]
    sparks[i] = nil
    spark.left = spark.left - dt
    if spark.left > 0 then
      spark.x, spark.z = spark.x + spark.vx * dt, spark.z + spark.vz * dt
      spark.vx, spark.vz = spark.vx * slowed, spark.vz * slowed
      kept = kept + 1
      sparks[kept] = spark
    end
  end
end

-- Each is a streak along its flight that ends as a dot. None shows past the Walls.
function Sparks.draw(sparks)
  local top, bottom = View.COURT.y, View.COURT.y + View.COURT.h - 1
  for _, spark in ipairs(sparks) do
    local x, y = View.to_screen(spark.x, spark.z)
    local tail_x, tail_y = View.to_screen(spark.x - spark.vx * STREAK, spark.z - spark.vz * STREAK)
    if y >= top and y <= bottom then
      local alpha = math.min(1, spark.left / (spark.life * FADE))
      gfx.line(x, y, tail_x, util.clamp(tail_y, top, bottom), spark.colour, alpha)
      gfx.rect_fill(util.round(x), util.round(y), 2, 2, spark.colour, alpha)
    end
  end
end

return Sparks
