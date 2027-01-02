-- Text placed by its middle or its right edge, or broken into lines.

local Text = {}

-- Draws `text` centred on (x, y), in pixels, `scale` times the font's size.
function Text.centred(text, x, y, colour, scale, alpha)
  scale = scale or 1
  local w, h = neko.measure_text(tostring(text), scale)
  gfx.text_ex(text, util.round(x - w / 2), util.round(y - h / 2), scale, 0, colour, alpha or 1, 0)
end

-- Draws `text` with its right edge at `right` and its top at `y`, in pixels.
function Text.right(text, right, y, colour)
  gfx.text(text, right - neko.measure_text(tostring(text)), y, colour)
end

-- `text` in as many lines as it takes to keep each within `width` pixels.
---@return string[]
function Text.wrapped(text, width)
  local lines = {}
  for word in text:gmatch("%S+") do
    local longer = lines[1] and lines[#lines] .. " " .. word
    if longer and neko.measure_text(longer) <= width then lines[#lines] = longer else table.insert(lines, word) end
  end
  return lines
end

return Text
