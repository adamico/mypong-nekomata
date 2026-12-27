-- Whether anyone's there: presses, mouse moves and coming back from a pause.

local Activity = require("src.activity")
local T = require("tests.support")

local tests = {}

-- One frame of play and its drawing, with the pointer at (x, y). Returns whether someone's there.
local function frame(activity, pressed, x, y)
  Activity.update(activity, pressed, x, y)
  Activity.drawn(activity)
  return activity.touched
end

tests["a press counts in the frame it comes, and only then"] = function()
  local activity = Activity.new()
  T.equal(frame(activity, false, 5, 5), false, "before")
  T.equal(frame(activity, true, 5, 5), true, "the press")
  T.equal(frame(activity, false, 5, 5), false, "after")
end

tests["a mouse move counts either way, and a still mouse doesn't, wherever it is"] = function()
  local activity = Activity.new()
  T.equal(frame(activity, false, 200, 90), false, "where it was all along")
  T.equal(frame(activity, false, 201, 90), true, "across")
  T.equal(frame(activity, false, 201, 90), false, "still")
  T.equal(frame(activity, false, 201, 89), true, "up")
end

tests["coming back from a pause counts, though its keys were never seen"] = function()
  local activity = Activity.new()
  frame(activity, false, 5, 5)
  for _ = 1, 3 do Activity.drawn(activity) end
  T.equal(frame(activity, false, 5, 5), true, "the first frame after it")
  T.equal(frame(activity, false, 5, 5), false, "the next")
end

return tests
