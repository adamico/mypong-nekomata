-- That every kind of Pick-up can be seen: its icon while it waits, and whatever shows that each player has it.

local Ball = require("src.ball")
local KINDS = require("src.pickup_kinds")
local PickupSupport = require("tests.pickup_support")
local PickupView = require("src.pickup_view")
local T = require("tests.support")

local tests = {}

-- How many things `draw` draws. The engine draws nothing outside a frame, so this stands in for it.
local function drawn_by(draw)
  local count, real = 0, gfx
  gfx = setmetatable({}, { __index = function() return function() count = count + 1 end end })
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

return tests
