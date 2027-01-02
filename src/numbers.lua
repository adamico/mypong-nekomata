-- Numbers as the player reads them. It draws nothing, so the rules can use it in their words.

local Numbers = {}

-- A whole number with its thousands apart: 1,000.
---@param number integer
function Numbers.with_commas(number)
  return (tostring(number):reverse():gsub("%d%d%d", "%0,"):reverse():gsub("^,", ""))
end

return Numbers
