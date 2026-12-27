-- What every test file needs: comparing, and stepping something for a while.

local Support = {}

Support.DT = 1 / 120
Support.LEFT, Support.RIGHT = -1, 1
Support.CYAN, Support.ORANGE = 1, 2

-- Fails unless `actual` is exactly `expected`.
function Support.equal(actual, expected, what)
  if actual ~= expected then
    error(("%s: expected %s, got %s"):format(what or "value", tostring(expected), tostring(actual)), 2)
  end
end

-- Fails unless `actual` is within `tolerance` of `expected`.
function Support.near(actual, expected, tolerance, what)
  if not (math.abs(actual - expected) <= tolerance) then
    error(("%s: expected about %s, got %s"):format(what or "value", tostring(expected), tostring(actual)), 2)
  end
end

-- Fails unless `condition` holds.
function Support.ok(condition, what)
  if not condition then error(what or "expected it to hold", 2) end
end

-- Fails unless two lists hold the same values in the same order.
function Support.same_list(actual, expected, what)
  what = what or "list"
  for i = 1, math.max(#actual, #expected) do
    if actual[i] ~= expected[i] then
      error(("%s, item %d: expected %s, got %s"):format(what, i, tostring(expected[i]), tostring(actual[i])), 2)
    end
  end
end

-- One field of every item of a list, such as the types of some events.
function Support.pluck(list, field)
  local values = {}
  for i, item in ipairs(list) do values[i] = item[field] end
  return values
end

return Support
