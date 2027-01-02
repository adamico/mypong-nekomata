-- How the title's menu moves, chooses and changes settings.

local LIST = require("src.achievement_list")
local TitleMenu = require("src.title_menu")
local T = require("tests.support")

local tests = {}

local IDLE = { move = 0, change = 0, confirm = false }

local function saved_at(cpu_level)
  return { highscore = 0, cpu_level = cpu_level or 2, mouse_player = 0, leaderboard = { player = {} } }
end

local function step(menu, saved, input)
  return TitleMenu.step(menu, setmetatable(input, { __index = IDLE }), saved)
end

local function described(outcome)
  local sides = outcome.setup and table.concat(outcome.setup.sides, " against ")
  return ("%s %s%s"):format(outcome.scene or "stays", sides or "", outcome.changed and "changed" or "")
end

tests["moving and confirming alone reaches everything that its keys do"] = function()
  local reached = {}
  for row, entry in ipairs(TitleMenu.ROWS) do
    local by_moving, by_key = TitleMenu.new(), TitleMenu.new()
    local saved, other_saved = saved_at(), saved_at()
    for _ = 2, row do step(by_moving, saved, { move = 1 }) end
    local outcome = described(step(by_moving, saved, { confirm = true }))
    T.equal(outcome, described(step(by_key, other_saved, { choice = entry.choice })), entry.choice)
    T.equal(saved.cpu_level, other_saved.cpu_level, "the CPU level after " .. entry.choice)
    reached[outcome] = true
  end
  for _, wanted in ipairs({ "play player against cpu", "play player against player", "stays changed", "leaderboard ", "achievements ", "help " }) do
    T.ok(reached[wanted], "nothing leads to: " .. wanted)
  end
end

tests["moving up from the first row goes to the last, and down again to the first"] = function()
  local menu = TitleMenu.new()
  step(menu, saved_at(), { move = -1 })
  T.equal(menu.at, #TitleMenu.ROWS)
  step(menu, saved_at(), { move = 1 })
  T.equal(menu.at, 1)
end

-- Runs `test` with a menu of `count` rows, each with its number as its choice.
local function with_rows(count, test)
  local real, rows = TitleMenu.ROWS, {}
  for i = 1, count do rows[i] = { choice = tostring(i), words = "Row " .. i, scene = "scene " .. i } end
  TitleMenu.ROWS = rows
  local ok, message = pcall(test)
  TitleMenu.ROWS = real
  if not ok then error(message, 0) end
end

local function shows(menu, first, last, when)
  T.same_list({ TitleMenu.shown(menu) }, { first, last }, "the first and last rows shown " .. when)
end

tests["seven rows all show, wherever the menu is"] = function()
  with_rows(7, function()
    local menu = TitleMenu.new()
    shows(menu, 1, 7, "at first")
    for row = 1, 7 do
      step(menu, saved_at(), { choice = tostring(row) })
      shows(menu, 1, 7, "at row " .. row)
    end
  end)
end

tests["with more than seven rows, moving past the last one shown scrolls, and back past the first"] = function()
  with_rows(9, function()
    local menu = TitleMenu.new()
    shows(menu, 1, 7, "at first")
    for _ = 1, 6 do step(menu, saved_at(), { move = 1 }) end
    shows(menu, 1, 7, "at row 7")
    step(menu, saved_at(), { move = 1 })
    shows(menu, 2, 8, "at row 8")
    step(menu, saved_at(), { move = 1 })
    shows(menu, 3, 9, "at row 9")
    for _ = 1, 6 do step(menu, saved_at(), { move = -1 }) end
    shows(menu, 3, 9, "back at row 3")
    step(menu, saved_at(), { move = -1 })
    shows(menu, 2, 8, "back at row 2")
  end)
end

tests["a menu kept from before it scrolled, over a live reload, shows its first rows"] = function()
  local menu = { at = 1 }
  shows(menu, 1, 7, "at first")
  step(menu, saved_at(), { move = 1 })
  shows(menu, 1, 7, "at row 2")
end

tests["going round from either end scrolls to the other"] = function()
  with_rows(9, function()
    local menu = TitleMenu.new()
    step(menu, saved_at(), { move = -1 })
    T.equal(menu.at, 9)
    shows(menu, 3, 9, "at the last row")
    step(menu, saved_at(), { move = 1 })
    T.equal(menu.at, 1)
    shows(menu, 1, 7, "at the first row again")
  end)
end

tests["a row's key works while the row is hidden, and scrolls to it"] = function()
  with_rows(9, function()
    local menu = TitleMenu.new()
    T.equal(step(menu, saved_at(), { choice = "9" }).scene, "scene 9")
    shows(menu, 3, 9, "after the last row's key")
    T.equal(step(menu, saved_at(), { choice = "2" }).scene, "scene 2")
    shows(menu, 2, 8, "after the second row's key")
  end)
end

tests["moving and confirming alone reaches every row, the hidden ones too"] = function()
  with_rows(9, function()
    for row = 1, 9 do
      local menu = TitleMenu.new()
      for _ = 2, row do step(menu, saved_at(), { move = 1 }) end
      T.equal(step(menu, saved_at(), { confirm = true }).scene, "scene " .. row)
    end
  end)
end

tests["the Achievements come just after the online top 10, with how many are unlocked"] = function()
  local choices = T.pluck(TitleMenu.ROWS, "choice")
  local at
  for i, choice in ipairs(choices) do at = choice == "leaderboard" and i + 1 or at end
  T.equal(choices[at], "achievements")
  local value, saved = TitleMenu.ROWS[at].value, saved_at()
  saved.achievements = { unlocked = {}, counts = {} }
  T.equal(value(saved), "0 / " .. #LIST)
  saved.achievements.unlocked = { game_and_match = true, from_later = true }
  T.equal(value(saved), "1 / " .. #LIST)
end

tests["the mouse is the last row"] = function()
  T.equal(TitleMenu.ROWS[#TitleMenu.ROWS].choice, "mouse")
end

tests["the CPU level goes both ways, round from Adaptive to the weakest"] = function()
  local menu, saved = TitleMenu.new(), saved_at(1)
  step(menu, saved, { choice = "cpu_level" })
  T.equal(saved.cpu_level, 2)
  T.ok(step(menu, saved, { change = -1 }).changed, "it's to be saved")
  T.equal(saved.cpu_level, 1)
  step(menu, saved, { change = -1 })
  T.equal(saved.cpu_level, 5)
  step(menu, saved, { change = 1 })
  T.equal(saved.cpu_level, 1)
end

tests["the mouse goes to player 1, then player 2, then no one, and it's to be saved"] = function()
  local menu, saved = TitleMenu.new(), saved_at()
  for _, player in ipairs({ 1, 2, 0 }) do
    T.ok(step(menu, saved, { choice = "mouse" }).changed)
    T.equal(saved.mouse_player, player)
  end
  step(menu, saved, { change = -1 })
  T.equal(saved.mouse_player, 2)
end

tests["left and right do nothing on a row that has nothing to change"] = function()
  local saved = saved_at()
  T.equal(described(step(TitleMenu.new(), saved, { change = 1 })), "stays ")
  T.equal(saved.cpu_level, 2)
end

tests["a key that isn't the title's does nothing"] = function()
  local menu = TitleMenu.new()
  T.equal(described(step(menu, saved_at(), { choice = "title" })), "stays ")
  T.equal(menu.at, 1)
end

tests["moving, choosing and changing a setting each have their Sound effect, and standing still has none"] = function()
  local menu, saved = TitleMenu.new(), saved_at()
  T.equal(step(menu, saved, {}).sound, nil, "standing still")
  T.equal(step(menu, saved, { change = 1 }).sound, nil, "nothing to change")
  T.equal(step(menu, saved, { move = 1 }).sound, "menu_move")
  T.equal(step(menu, saved, { confirm = true }).sound, "menu_confirm")
  T.equal(step(menu, saved, { choice = "help" }).sound, "menu_confirm")
  T.equal(step(menu, saved, { choice = "cpu_level" }).sound, "menu_confirm")
  T.equal(step(menu, saved, { change = -1 }).sound, "menu_move", "a setting's arrows")
end

return tests
