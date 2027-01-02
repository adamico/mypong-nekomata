-- Full Hands: three kinds of Pick-up in one Rally, used up or not.

local KINDS = 3

return {
  id = "full_hands", name = "Full Hands", how = "Collect three kinds of Pick-up in one Rally",
  on = {
    pickup_collected = function(event, play)
      if event.player ~= play.player then return false end
      play.rally[event.kind] = true
      local count = 0
      for _ in pairs(play.rally) do count = count + 1 end
      return count >= KINDS
    end,
  },
}
