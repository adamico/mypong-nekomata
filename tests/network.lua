-- A stand-in for the online leaderboard's server, for the tests that need one: a test plays the server's part.

local Online = require("src.online")
local Saved = require("src.saved")

local Network = {}

---@class Network.Connection stands in for Nekomata's connection
---@field url string
---@field sent string[] what the game sent, without spaces
---@field closing boolean the game closed it
---@field private waiting Nekomata.ConnectionEvent[]
local Connection = {}
Connection.__index = Connection

function Connection:events()
  return function() return table.remove(self.waiting, 1) end
end

function Connection:send(text)
  table.insert(self.sent, (text:gsub("%s", "")))
  return true
end

function Connection:close() self.closing = true end

function Connection:happens(event) table.insert(self.waiting, event) end

-- Whether the last message sent has `field` as `value`, which is a string as JSON writes it.
function Connection:asked(field, value)
  return (self.sent[#self.sent] or ""):find(('"%s":%s'):format(field, value), 1, true) ~= nil
end

-- Runs `play(game)`. `game` has the `state`, on the title screen with what `raw` holds as its saved data, the
-- `connections` opened so far, the times it `stored` that data, and these:
--   step(seconds)  lets time pass, a frame at least
--   open()         accepts the last connection
--   answer(text)   answers its last message
--   hang_up()      ends it
function Network.with(raw, play)
  local real_connect, real_store = net.connect, Saved.store
  local connections = {}
  local game = { connections = connections, stored = 0 }
  game.state = { time = 0, scene = "title", saved = Saved.from(raw) }
  game.state.online = Online.new(game.state.saved)
  net.connect = function(url)
    local connection = setmetatable({ url = url, sent = {}, waiting = {}, closing = false }, Connection)
    table.insert(connections, connection)
    return connection
  end
  Saved.store = function() game.stored = game.stored + 1 end
  function game.step(seconds)
    for _ = 1, math.max(1, math.floor((seconds or 0) * 60 + 0.5)) do
      if Online.update(game.state, 1 / 60) then Saved.store(game.state.saved) end
    end
  end
  local function happens(event)
    connections[#connections]:happens(event)
    game.step()
  end
  function game.open() happens({ type = "open" }) end
  function game.answer(text) happens({ type = "message", data = text, binary = false }) end
  function game.hang_up() happens({ type = "close", reason = "", clean = true }) end
  local ok, message = pcall(play, game)
  net.connect, Saved.store = real_connect, real_store
  if not ok then error(message, 0) end
end

return Network
