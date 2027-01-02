-- The help's pages: that every control is on one of them, with the README's tables as the list.

local Devices = require("src.devices")
local HelpPages = require("src.help_pages")
local KINDS = require("src.pickup_kinds")
local T = require("tests.support")

local tests = {}

-- The keys that a page of the help shows, all in one string, as " W S Space ".
local function keys_on(title)
  for _, page in ipairs(HelpPages) do
    if page.title == title then
      local shown = {}
      for _, line in ipairs(page) do
        local items = type(line.keys) == "function" and line.keys(Devices.new()) or line.keys or {}
        for _, item in ipairs(items) do
          for _, key in ipairs(type(item) == "table" and item or {}) do table.insert(shown, key) end
        end
      end
      return " " .. table.concat(shown, " ") .. " "
    end
  end
  error("no page called " .. title)
end

tests["each page lists every key that does something there, and a gamepad's way out of the Playground"] = function()
  for title, keys in pairs({
    TITLE = { "up", "down", "W", "S", "left", "right", "Space", "1", "2", "3", "D", "0", "L", "A", "H" },
    PLAYGROUND = { "3", "1", "2", "D", "R", "-", "+", "U", "H", "X", "B" },
    ["DURING PLAY"] = { "Enter", "Esc", "P", "Shift", "M", "Space", "1", "2", "3", "L", "X" },
  }) do
    local shown = keys_on(title)
    for _, key in ipairs(keys) do T.ok(shown:find(" " .. key .. " ", 1, true), key .. " isn't on " .. title) end
  end
end

-- Everything that the page on Pick-ups writes, each with where it is.
local function written_on_pickups()
  local page
  for _, each in ipairs(HelpPages) do page = each.title == "PICK-UPS" and each or page end
  local texts, real, y = {}, gfx, 0
  gfx = setmetatable({ text = function(text, x) table.insert(texts, { text = text, x = x }) end }, {
    __index = function() return function() end end,
  })
  local ok, message = pcall(function()
    for _, line in ipairs(page) do
      if line.picture then line.picture(y, 0, Devices.new()) else table.insert(texts, { text = line.words, x = 80 }) end
      y = y + (line.height or 15)
    end
  end)
  gfx = real
  if not ok then error(message, 0) end
  return texts, y
end

tests["the page on Pick-ups says what each kind does, inside its panel, with room for four"] = function()
  local texts, height = written_on_pickups()
  local all = {}
  for _, each in ipairs(texts) do
    table.insert(all, each.text)
    T.ok(each.x + neko.measure_text(each.text) <= 414, "too wide: " .. each.text)
  end
  all = "\n" .. table.concat(all, "\n") .. "\n"
  T.ok(all:find("every 6 Returns", 1, true), "when one appears")
  for _, kind in ipairs(KINDS) do
    T.ok(all:find("\n" .. kind.name .. "\n", 1, true), kind.name)
    T.ok(#kind.help >= 1 and #kind.help <= 2, kind.name .. " has one or two lines")
    for _, line in ipairs(kind.help) do T.ok(all:find(line, 1, true), line) end
  end
  T.ok(height + 32 * (4 - #KINDS) <= 166, "four kinds are too tall")
end

tests["no line of any page runs out of its panel"] = function()
  for _, page in ipairs(HelpPages) do
    for _, line in ipairs(page) do
      local x = line.keys and 190 or 80
      T.ok(x + neko.measure_text(line.words or line.heading or "") <= 414, page.title .. ": " .. tostring(line.words))
    end
  end
end

return tests
