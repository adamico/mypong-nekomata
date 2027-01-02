-- The help's page on Pick-ups: when one appears, then what each kind in src/pickup_kinds.lua does, in its own `help`
-- words beside its icon. There's room for four kinds.

local Colours = require("src.colours")
local KINDS = require("src.pickup_kinds")
local Pickups = require("src.pickups")
local PickupView = require("src.pickup_view")

local ICON_X, NAME_X, WORDS_X = 90, 112, 184
local ROW_H, LINE_H = 32, 12
local MIDDLE, TEXT_UP = 18, 7 -- a row's middle from its top, and from there up to where a line of text starts

local function draw_kind(kind, y)
  local middle = y + MIDDLE
  PickupView.draw_at(kind.key, ICON_X, middle)
  gfx.text(kind.name, NAME_X, middle - TEXT_UP, Colours.YELLOW)
  local top = middle - TEXT_UP - (#kind.help - 1) * LINE_H / 2
  for i, words in ipairs(kind.help) do gfx.text(words, WORDS_X, top + (i - 1) * LINE_H, Colours.WHITE) end
end

local page = {
  title = "PICK-UPS",
  { words = ("After every %d Returns one appears on the Net. Send"):format(Pickups.EVERY) },
  { words = "the Ball through it, and it helps you at once." },
}
for _, kind in ipairs(KINDS) do
  table.insert(page, { picture = function(y) draw_kind(kind, y) end, height = ROW_H })
end
return page
