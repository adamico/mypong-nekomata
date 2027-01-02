-- That every kind of Pick-up can be seen: its icon while it waits, and whatever shows that each player has it.

local Ball = require("src.ball")
local Growth = require("src.growth")
local KINDS = require("src.pickup_kinds")
local PickupSupport = require("tests.pickup_support")
local PickupView = require("src.pickup_view")
local T = require("tests.support")
local View = require("src.view")

local tests = {}

-- How many things `draw` draws, or how many with one call of `gfx`'s alone. The engine draws nothing outside a frame, so this stands in for it.
local function drawn_by(draw, call)
  local count, real = 0, gfx
  gfx = setmetatable({}, { __index = function(_, name)
    return function() if name == (call or name) then count = count + 1 end end
  end })
  local ok, message = pcall(draw)
  gfx = real
  if not ok then error(message, 0) end
  return count
end

tests["every kind shows while it waits on the Net"] = function()
  for _, kind in ipairs(KINDS) do
    local session = PickupSupport.rally_with(Ball.new({ x = 5 }))
    T.equal(drawn_by(function() PickupView.draw(session, 0) end), 0, "with none")
    PickupSupport.wait_on_net(session, kind.key, 0)
    T.ok(drawn_by(function() PickupView.draw(session, 0) end) > 0, kind.key)
  end
end

tests["a Shield shows across its collector's end"] = function()
  for _, player in ipairs({ T.CYAN, T.ORANGE }) do
    local session = PickupSupport.rally_with(Ball.new({ x = 5 }))
    PickupSupport.give(session, player, "shield")
    T.ok(drawn_by(function() PickupView.draw(session, 0) end) > 0)
  end
end

tests["a Magnet tints its collector's Paddle until the Catch"] = function()
  local still = { { squash = 0, give = 0, growth = Growth.new() }, { squash = 0, give = 0, growth = Growth.new() } }
  for _, player in ipairs({ T.CYAN, T.ORANGE }) do
    local session = PickupSupport.rally_with(Ball.new({ x = player == T.CYAN and -12 or 12, vx = player == T.CYAN and -7.5 or 7.5 }))
    local function count() return drawn_by(function() View.draw_pieces(session, still, 1, 0) end, "line_ex") end
    local without = count()
    PickupSupport.give(session, player, "magnet")
    T.ok(count() > without, "the tint")
    PickupSupport.until_event(session, "catch")
    T.equal(count(), without)
  end
end

return tests
