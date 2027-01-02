-- Filled shapes that can sit between two pixels. `gfx.circ_fill` and `gfx.line_ex` round their places to whole pixels, so
-- a Ball moving a pixel and a half a frame goes 1, 2, 1, 2. Here the pixels along the rim are as clear as the
-- shape covers them, so its picture moves as evenly as it does.

local SoftShapes = {}

-- A line from one end to the other, `r` pixels to either side. Past an end it's round, unless that end is flat.
---@class SoftShapes.Line
---@field x1 number
---@field y1 number
---@field x2 number
---@field y2 number
---@field r number
---@field flat_start? boolean
---@field flat_end? boolean

-- How much of the pixel around `x`, `y` a line covers, 0 to 1. It's `length` long, towards `ux`, `uy`.
local function cover(line, ux, uy, length, x, y)
  local dx, dy = x - line.x1, y - line.y1
  local along, across = dx * ux + dy * uy, dy * ux - dx * uy
  local past, ends = 0, 1
  if along < 0.5 and line.flat_start then
    ends = util.clamp(along + 0.5, 0, 1)
  elseif along < 0 then
    past = along
  end
  if along > length - 0.5 and line.flat_end then
    ends = ends * util.clamp(length - along + 0.5, 0, 1)
  elseif along > length then
    past = along - length
  end
  return util.clamp(line.r + 0.5 - math.sqrt(across * across + past * past), 0, 1) * ends
end

-- From which x to which a row can hold any of a line: the part of it near enough to `y`, and `reach` to either side.
local function span(line, y, reach)
  local rise = line.y2 - line.y1
  local from, to = 0, 1
  if math.abs(rise) > 1e-9 then
    from, to = (y - reach - line.y1) / rise, (y + reach - line.y1) / rise
    if from > to then from, to = to, from end
    from, to = util.clamp(from, 0, 1), util.clamp(to, 0, 1)
  end
  local x_from, x_to = util.lerp(line.x1, line.x2, from), util.lerp(line.x1, line.x2, to)
  return math.min(x_from, x_to) - reach, math.max(x_from, x_to) + reach
end

-- The rows of a line that are alike, from the first to the last: an upright one's between its ends. Without any the
-- last is before the first.
local function alike_rows(line)
  if line.x1 ~= line.x2 then return 0, -1 end
  return math.ceil(math.min(line.y1, line.y2)), math.floor(math.max(line.y1, line.y2)) - 1
end

-- One row of pixels at a time, or all those alike at once, as a shape has to cost little: from each side the rim's
-- pixels one by one, then a run of the ones fully covered between them.
---@param line SoftShapes.Line
---@param colour integer
---@param alpha? number
local function draw(line, colour, alpha)
  if line.r <= 0 then return end
  alpha = alpha or 1
  local dx, dy, reach = line.x2 - line.x1, line.y2 - line.y1, line.r + 0.5
  local length = math.sqrt(dx * dx + dy * dy)
  local ux, uy = 1, 0
  if length > 0 then ux, uy = dx / length, dy / length end
  local first_alike, last_alike = alike_rows(line)
  local row, last_row = math.floor(math.min(line.y1, line.y2) - reach), math.floor(math.max(line.y1, line.y2) + reach)

  -- Draws the rim from `column` on, until a pixel fully covered or `stop`. Returns where that is.
  local function draw_rim(column, stop, way, rows)
    while (stop - column) * way >= 0 do
      local covered = cover(line, ux, uy, length, column + 0.5, row + 0.5)
      if covered == 1 then break end
      if covered > 0 then gfx.rect_fill(column, row, 1, rows, colour, alpha * covered) end
      column = column + way
    end
    return column
  end

  while row <= last_row do
    local rows = row == first_alike and math.max(1, last_alike - row + 1) or 1
    local from, to = span(line, row + 0.5, reach)
    from, to = math.floor(from), math.floor(to)
    local left = draw_rim(from, to, 1, rows)
    if left <= to then
      local right = draw_rim(to, left, -1, rows)
      gfx.rect_fill(left, row, right - left + 1, rows, colour, alpha)
    end
    row = row + rows
  end
end

-- Around `x`, `y`, `r` pixels around, like `gfx.circ_fill`.
function SoftShapes.circle(x, y, r, colour, alpha)
  draw({ x1 = x, y1 = y, x2 = x, y2 = y, r = r }, colour, alpha)
end

-- Round at both ends, which are `r` past `x1`, `y1` and `x2`, `y2`.
function SoftShapes.capsule(x1, y1, x2, y2, r, colour, alpha)
  draw({ x1 = x1, y1 = y1, x2 = x2, y2 = y2, r = r }, colour, alpha)
end

-- A capsule cut flat at `x1`, `y1`.
function SoftShapes.half_capsule(x1, y1, x2, y2, r, colour, alpha)
  draw({ x1 = x1, y1 = y1, x2 = x2, y2 = y2, r = r, flat_start = true }, colour, alpha)
end

-- Flat at both ends, like `gfx.line_ex`, but `r` to either side.
function SoftShapes.bar(x1, y1, x2, y2, r, colour, alpha)
  draw({ x1 = x1, y1 = y1, x2 = x2, y2 = y2, r = r, flat_start = true, flat_end = true }, colour, alpha)
end

return SoftShapes
