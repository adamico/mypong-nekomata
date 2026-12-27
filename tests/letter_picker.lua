-- Picking three letters with a menu's controls.

local LetterPicker = require("src.letter_picker")
local T = require("tests.support")

local tests = {}

local function press(picker, input)
  return LetterPicker.step(picker, setmetatable(input, { __index = { move = 0, change = 0, confirm = false } }))
end

tests["up turns to the next letter and down to the one before, round from A to Z"] = function()
  local picker = LetterPicker.new()
  press(picker, { move = 1 })
  T.equal(LetterPicker.word(picker), "ZAA")
  press(picker, { move = -1 })
  press(picker, { move = -1 })
  T.equal(LetterPicker.word(picker), "BAA")
end

tests["confirming goes through the letters, and gives them at OK"] = function()
  local picker = LetterPicker.new("NEK")
  for _ = 1, 3 do T.equal(press(picker, { confirm = true }), nil) end
  T.equal(press(picker, { move = 1 }), nil, "turning at OK")
  T.equal(press(picker, { confirm = true }), "NEK")
end

tests["left and right stop at the first letter and at OK"] = function()
  local picker = LetterPicker.new("NEK")
  press(picker, { change = -1 })
  T.equal(picker.at, 1)
  for _ = 1, 6 do press(picker, { change = 1 }) end
  T.equal(picker.at, LetterPicker.OK)
end

return tests
