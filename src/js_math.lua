-- The JavaScript maths the rules were written with, giving the same last digits, so
-- a Match recorded from the Omarchy version plays the same here (ADR-0023).

local JsMath = {}

-- v held between lo and hi.
function JsMath.clamp(v, lo, hi)
  return math.min(hi, math.max(lo, v))
end

-- -1, 0 or 1.
function JsMath.sign(v)
  return v > 0 and 1 or v < 0 and -1 or 0
end

-- The first of these that isn't 0, as JavaScript's `a || b || c`; the last if all are.
function JsMath.first_nonzero(a, b, c)
  if a ~= 0 then return a end
  if b ~= 0 or c == nil then return b end
  return c
end

-- The length of (a, b), scaled by the longer side first as V8's Math.hypot does: a plain square
-- root often differs in the last digit.
function JsMath.hypot(a, b)
  a, b = math.abs(a), math.abs(b)
  local longest = math.max(a, b)
  if longest == 0 then return 0 end
  a, b = a / longest, b / longest
  return math.sqrt(a * a + b * b) * longest
end

return JsMath
