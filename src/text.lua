-- Text placed by its middle.

local Text = {}

-- Draws `text` centred on (x, y), in pixels, `scale` times the font's size.
function Text.centred(text, x, y, colour, scale, alpha)
  scale = scale or 1
  local w, h = neko.measure_text(tostring(text), scale)
  gfx.text_ex(text, util.round(x - w / 2), util.round(y - h / 2), scale, 0, colour, alpha or 1, 0)
end

return Text
