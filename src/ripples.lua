-- Ripples: rings that spread over the Court's floor from where something hit. Their state is a
-- plain list, kept in `State`.

local View = require("src.view")

local Ripples = {}

local LIFE = 0.35 -- seconds
local START_R = 4 -- pixels
local ALPHA = 0.8
local SEGMENTS = 28

-- A ring from a point of the Court that grows to `size` pixels around.
function Ripples.start(ripples, x, z, size, colour)
  table.insert(ripples, { x = x, z = z, size = size, colour = colour, age = 0 })
end

-- One frame of `dt`.
function Ripples.update(ripples, dt)
  for i = #ripples, 1, -1 do
    ripples[i].age = ripples[i].age + dt / LIFE
    if ripples[i].age >= 1 then table.remove(ripples, i) end
  end
end

-- A ring, less what would lie past the Walls.
local function draw_ring(x, y, r, colour, alpha)
  local top, bottom = View.COURT.y, View.COURT.y + View.COURT.h
  local last_x, last_y = x + r, y
  for i = 1, SEGMENTS do
    local angle = i / SEGMENTS * 2 * math.pi
    local next_x, next_y = x + math.cos(angle) * r, y + math.sin(angle) * r
    if math.min(last_y, next_y) >= top and math.max(last_y, next_y) <= bottom then
      gfx.line_ex(last_x, last_y, next_x, next_y, 2, colour, alpha)
    end
    last_x, last_y = next_x, next_y
  end
end

-- They spread fast, then slow down as they fade.
function Ripples.draw(ripples)
  for _, ripple in ipairs(ripples) do
    local x, y = View.to_screen(ripple.x, ripple.z)
    local left = 1 - ripple.age
    draw_ring(x, y, util.lerp(START_R, ripple.size, 1 - left * left), ripple.colour, ALPHA * left)
  end
end

return Ripples
