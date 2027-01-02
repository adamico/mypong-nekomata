-- The screen that lists the Achievements: how it's reached and left, and what it shows of each.

local AchievementBook = require("src.achievement_book")
local AchievementIcons = require("src.achievement_icons")
local AchievementSupport = require("tests.achievement_support")
local Devices = require("src.devices")
local Effects = require("sounds.effects")
local LIST = require("src.achievement_list")
local Saved = require("src.saved")
local Scenes = require("src.scenes")
local T = require("tests.support")
local View = require("src.view")

local tests = {}

local PAD = 2 -- a gamepad's player number

-- As many as the screen has to hold, with the longest words planned.
local TWELVE = {}
for i = 1, 12 do
  TWELVE[i] = { id = "made_up_" .. i, name = "Hold That Thought", how = "Win three Rallies in a row, each with a Smash as the last Return", on = {} }
end
TWELVE[6].goal, TWELVE[12].goal = 1000, 1000

-- The title screen, with these saved Achievements.
local function title_with(achievements)
  local state = { time = 0, saved = Saved.from({ achievements = achievements }), devices = Devices.new(), activity = { touched = false } }
  AchievementBook.start(state)
  Scenes:change(state, "title")
  return state
end

-- One frame with this key, or button of a gamepad, just pressed.
local function press(state, name)
  local real, play = input, Effects.play
  local code, heard = real[name], nil
  local is_button = not name:find("^KEY_")
  state.devices.joined = is_button and { PAD } or {}
  input = setmetatable({
    key_held = function(key) return not is_button and key == code end,
    key_pressed = function(key) return not is_button and key == code end,
    held = function(action, number) return is_button and number == PAD and action == code end,
    pressed = function(action, number) return is_button and number == PAD and action == code end,
  }, { __index = real })
  Effects.play = function(key) heard = key end
  local ok, message = pcall(Scenes.update, Scenes, state, 1 / 60)
  input, Effects.play = real, play
  if not ok then error(message, 0) end
  return heard
end

-- Every text the screen draws: its `text`, where its cell is (`x`, `y`, `right`) and its `colour`.
local function written(state)
  local texts, real = {}, gfx
  local function add(text, x, y, colour, scale)
    local width = neko.measure_text(tostring(text), scale)
    table.insert(texts, { text = tostring(text), x = x, y = y, right = x + width, colour = colour, scale = scale })
  end
  gfx = setmetatable({
    text = function(text, x, y, colour) add(text, x, y, colour, 1) end,
    text_ex = function(text, x, y, scale, _, colour) add(text, x, y, colour, scale) end,
  }, { __index = function() return function() end end })
  local ok, message = pcall(Scenes.draw, Scenes, state)
  gfx = real
  if not ok then error(message, 0) end
  return texts
end

local function find(texts, wanted)
  for _, each in ipairs(texts) do
    if each.text == wanted then return each end
  end
  error("nothing says " .. wanted, 2)
end

tests["A on the title opens it, and each key and button that goes back leaves it, with its Sound effect"] = function()
  for _, name in ipairs({ "KEY_X", "KEY_A", "KEY_SPACE", "BTN1", "BTN2" }) do
    local state = title_with(nil)
    press(state, "KEY_A")
    T.equal(state.scene, "achievements")
    T.equal(press(state, "KEY_DOWN"), nil, "the sound of a key that does nothing")
    T.equal(state.scene, "achievements")
    T.equal(press(state, name), "menu_back", name)
    T.equal(state.scene, "title", name)
  end
end

tests["each one shows its name and how to get it, greyed while locked"] = function()
  local colours = {}
  for _, unlocked in ipairs({ {}, { game_and_match = true } }) do
    local state = title_with({ unlocked = unlocked })
    press(state, "KEY_A")
    local texts = written(state)
    table.insert(colours, { find(texts, "Game and Match").colour, find(texts, "Win a Match").colour })
  end
  T.ok(colours[1][1] ~= colours[2][1], "the name's colour")
  T.ok(colours[1][2] ~= colours[2][2], "the colour of how to get it")
end

tests["every Achievement has an icon"] = function()
  for _, achievement in ipairs(LIST) do T.ok(AchievementIcons.ICONS[achievement.id], achievement.id) end
end

tests["one that counts shows how far it is, up to its goal"] = function()
  AchievementSupport.with_list({ TWELVE[6] }, function()
    for count, words in pairs({ [412] = "412 / 1,000", [1000] = "1,000 / 1,000", [0] = "0 / 1,000" }) do
      local state = title_with({ counts = { made_up_6 = count } })
      press(state, "KEY_A")
      find(written(state), words)
    end
  end)
end

tests["twelve fit on the screen, and no text runs into another"] = function()
  AchievementSupport.with_list(TWELVE, function()
    local state = title_with({ unlocked = { made_up_1 = true }, counts = { made_up_6 = 412, made_up_12 = 999 } })
    press(state, "KEY_A")
    local texts, names = written(state), 0
    for i, each in ipairs(texts) do
      if each.text == "Hold That Thought" then names = names + 1 end
      T.ok(each.x >= 14 and each.right <= View.WIDTH - 14, "off the panel: " .. each.text)
      T.ok(each.y >= 8 and each.y + 12 <= View.HEIGHT - 8, "off the panel: " .. each.text)
      for j = i + 1, #texts do
        local other = texts[j]
        local apart = each.right < other.x or other.right < each.x or math.abs(each.y - other.y) >= 10
        T.ok(apart, each.text .. " runs into " .. other.text)
      end
    end
    T.equal(names, 12)
  end)
end

return tests
