-- A filled circle that can sit between two pixels. `gfx.circ_fill` rounds its place to a whole pixel, so a
-- Ball moving a pixel and a half a frame goes 1, 2, 1, 2. Here the pixels along the rim are as clear as the
-- circle covers them, so its picture moves as evenly as it does.

local SoftCircle = {}

-- How much of the pixel `dx`, `dy` away from the centre a circle of radius `r` covers, 0 to 1.
local function cover(dx, dy, r)
  return util.clamp(r + 0.5 - math.sqrt(dx * dx + dy * dy), 0, 1)
end

-- One row of pixels: a run of the ones fully covered, and the rim's one by one.
local function draw_row(x, row, dy, r, colour, alpha)
  local reach = math.sqrt(math.max(0, (r + 0.5) ^ 2 - dy * dy))
  local run_from, run = nil, 0
  for column = math.floor(x - reach), math.floor(x + reach) do
    local covered = cover(column + 0.5 - x, dy, r)
    if covered == 1 then
      run_from, run = run_from or column, run + 1
    elseif covered > 0 then
      gfx.px(column, row, colour, alpha * covered)
    end
  end
  if run_from then gfx.rect_fill(run_from, row, run, 1, colour, alpha) end
end

-- Around `x`, `y`, `r` pixels around, like `gfx.circ_fill`.
---@param x number
---@param y number
---@param r number
---@param colour integer
---@param alpha? number
function SoftCircle.draw(x, y, r, colour, alpha)
  if r <= 0 then return end
  for row = math.floor(y - r - 0.5), math.floor(y + r + 0.5) do
    draw_row(x, row, row + 0.5 - y, r, colour, alpha or 1)
  end
end

return SoftCircle
