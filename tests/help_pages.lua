-- The help's pages: that every control is on one of them, with the README's tables as the list.

local Devices = require("src.devices")
local HelpPages = require("src.help_pages")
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
    TITLE = { "up", "down", "W", "S", "left", "right", "Space", "1", "2", "3", "D", "0", "L", "H" },
    PLAYGROUND = { "3", "1", "2", "D", "R", "-", "+", "H", "X", "B" },
    ["DURING PLAY"] = { "Enter", "Esc", "P", "Shift", "M", "Space", "1", "2", "3", "L", "X" },
  }) do
    local shown = keys_on(title)
    for _, key in ipairs(keys) do T.ok(shown:find(" " .. key .. " ", 1, true), key .. " isn't on " .. title) end
  end
end

return tests
