-- Picking the three letters to sign with on the online leaderboard: up and down turn a letter, left and right
-- move between them and OK. Its state is the table from `LetterPicker.new`.

local LetterPicker = {}

local FIRST, LAST = ("A"):byte(), ("Z"):byte()
local COUNT = 3
LetterPicker.OK = COUNT + 1 -- the place after the letters

---@class LetterPicker
---@field letters string[]
---@field at integer the letter that turns, or LetterPicker.OK

---@param letters? string to start from
---@return LetterPicker
function LetterPicker.new(letters)
  local picker = { letters = {}, at = 1 }
  for letter in (letters or "AAA"):gmatch(".") do table.insert(picker.letters, letter) end
  return picker
end

---@return string
function LetterPicker.word(picker)
  return table.concat(picker.letters)
end

-- One frame's input. Returns the letters once they're confirmed.
---@param picker LetterPicker
---@param input TitleMenu.Input
---@return string?
function LetterPicker.step(picker, input)
  local letter = picker.letters[picker.at]
  if letter and input.move ~= 0 then
    picker.letters[picker.at] = string.char(util.wrap(letter:byte() - input.move, FIRST, LAST + 1))
  end
  picker.at = util.clamp(picker.at + input.change, 1, LetterPicker.OK)
  if not input.confirm then return nil end
  if picker.at == LetterPicker.OK then return LetterPicker.word(picker) end
  picker.at = picker.at + 1
end

return LetterPicker
