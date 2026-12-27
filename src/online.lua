-- The game's link to the online leaderboard (ADR-0022): the one module that opens a connection. It posts the best
-- Points the server hasn't taken yet, tells it of a player's other letters or that they stopped, and asks for
-- the top 10. Its state is the table from `Online.new`, kept in `State.online`, connection included.
--
-- Each connection sends what there is to send, one message at a time, and ends. A failure shows no error: what
-- wasn't sent waits, saved, for a later connection. The messages are described in the server's README:
-- https://github.com/nekomata-engine/leaderboard

local Identity = require("src.identity")
local Saved = require("src.saved")

---@class Online.Entry
---@field rank integer
---@field letters string
---@field points integer

---@class Online.Standing the player's own place
---@field rank integer
---@field points integer their best

---@class Online.Board
---@field entries Online.Entry[] best first
---@field own? Online.Standing

---@class Online
---@field phase "idle"|"connecting"|"asking"|"closing"
---@field rest number          seconds until it may connect again
---@field hurried boolean      something new to send came up, which doesn't wait for the rest
---@field patience number      seconds the server still has to connect or to answer
---@field connection? Nekomata.Connection none while idle
---@field sent? table          the message that waits for its answer
---@field list_wanted boolean  a screen shows the top 10
---@field board? Online.Board  the last one received
---@field failed boolean       the last connection ended without an answer
---@field posted? Online.Standing the player's place, once the last Match's Points have been taken
local Online = {}

Online.SERVER = "wss://leaderboard.nekomata-engine.workers.dev"
Online.GAME_ID = "com.kc00l.mypong" -- as in main.lua and the server's src/games.js
Online.RULES = 1 -- raise it, there first, when Points are earned another way: each has a list of its own
Online.TOP = 10

local REST, PATIENCE = 30, 15 -- seconds

---@return Online
function Online.new()
  return { phase = "idle", rest = 0, hurried = false, patience = 0, list_wanted = false, failed = false }
end

-- Sends what's new without waiting for the rest between two connections.
---@param online Online
function Online.hurry(online)
  online.hurried = true
end

-- The next message there is to send, or nil. A removal goes before anything else: it would take away what was
-- posted before it. Other letters go after the Points, whose entry they change.
local function next_message(online, saved)
  local identity, unposted = saved.identity, saved.unposted
  if identity.waiting == "remove" then return { type = "remove", player = identity.id } end
  if Identity.can_post(identity) then
    if unposted.points > 0 then
      -- The server counts waves, for other games. A Match is one.
      return {
        type = "post", player = identity.id, letters = identity.letters, score = unposted.points,
        start_wave = 1, wave = 1, seconds = unposted.seconds,
      }
    end
    if identity.waiting == "letters" then
      return { type = "letters", player = identity.id, letters = identity.letters }
    end
  end
  if online.list_wanted then return { type = "list", player = identity.posting and identity.id or nil } end
end

local function finish(online)
  online.phase, online.sent = "closing", nil
  online.connection:close()
end

local function ask_next(online, saved)
  local message = next_message(online, saved)
  if not message then return finish(online) end
  message.rules = Online.RULES
  online.phase, online.patience, online.hurried, online.sent = "asking", PATIENCE, false, message
  online.connection:send(neko.to_json(message))
end

local function split(line)
  local fields = {}
  for field in (line .. "\t"):gmatch("([^\t]*)\t") do table.insert(fields, field) end
  return fields
end

-- What each line of an answer adds to it, by its first field. Lines of other kinds are for later games.
local READ_LINE = {
  entry = function(answer, fields)
    local rank, letters, points = math.tointeger(tonumber(fields[2])), fields[3], math.tointeger(tonumber(fields[4]))
    if rank and points and Identity.are_letters(letters) and #answer.entries < Online.TOP then
      table.insert(answer.entries, { rank = rank, letters = letters, points = points })
    end
  end,
  own = function(answer, fields)
    local rank, points = math.tointeger(tonumber(fields[2])), math.tointeger(tonumber(fields[3]))
    if rank and points then answer.own = { rank = rank, points = points } end
  end,
  removed = function(answer) answer.removed = true end,
}

-- An answer: a `refused` reason, or a Board, with `removed` for a removal. Nil for a text that's neither.
local function read_answer(text)
  local answer
  for line in text:gmatch("[^\n]+") do
    local fields = split(line)
    if answer then
      if READ_LINE[fields[1]] then READ_LINE[fields[1]](answer, fields) end
    elseif fields[1] == "refused" and fields[2] then
      return { refused = fields[2] }
    elseif fields[1] == "list" then
      answer = { entries = {} }
    else
      return nil
    end
  end
  return answer
end

-- What the answer to `sent` changes in what's saved. The player can have changed their mind since it was sent.
local function settle(online, saved, sent, answer)
  local identity, unposted = saved.identity, saved.unposted
  if sent.player ~= identity.id then return end -- the save data was cleared meanwhile
  if answer.refused == "letters" then
    identity.refused = sent.letters
  elseif sent.type == "post" then
    if unposted.points <= sent.score then saved.unposted = Saved.nothing_unposted() end
    if identity.posting then online.posted = answer.own end
  elseif sent.type == "remove" or sent.type == identity.waiting and sent.letters == identity.letters then
    identity.waiting = nil
  else
    return
  end
  Saved.store(saved)
end

local function receive(online, saved, text)
  local sent, answer = online.sent, read_answer(text)
  if online.phase ~= "asking" then return end
  -- These pass, or say nothing about what was sent: it stays for a later connection. Any other refusal is final.
  if not answer or answer.refused == "too-often" or sent.type == "remove" and not answer.removed then
    return finish(online)
  end
  if not answer.refused then
    online.board, online.failed = { entries = answer.entries, own = answer.own }, false
  end
  if sent.type == "list" then online.list_wanted = false else settle(online, saved, sent, answer) end
  ask_next(online, saved)
end

local function closed(online)
  online.phase, online.connection, online.sent = "idle", nil, nil
  online.rest, online.list_wanted = REST, false
end

local function connect(online)
  online.phase, online.patience, online.hurried, online.failed = "connecting", PATIENCE, false, true
  online.connection = net.connect(Online.SERVER .. "/" .. Online.GAME_ID)
end

-- One frame. It connects only when it `may`, and goes on with an open connection whatever happens.
---@param online Online
---@param saved Saved
---@param dt number
---@param may boolean
function Online.update(online, saved, dt, may)
  if online.phase == "idle" then
    online.rest = math.max(0, online.rest - dt)
    if may and (online.rest == 0 or online.hurried) and next_message(online, saved) then connect(online) end
    return
  end
  for event in online.connection:events() do
    if event.type == "open" and online.phase == "connecting" then
      ask_next(online, saved)
    elseif event.type == "message" then
      receive(online, saved, event.data)
    elseif event.type == "close" then
      return closed(online)
    end
  end
  online.patience = online.patience - dt
  if online.patience <= 0 and online.phase ~= "closing" then finish(online) end
end

-- Asks for the top 10, and again after each rest. For a screen that shows it to call every frame.
---@param online Online
function Online.want_list(online)
  if online.phase == "idle" and online.rest == 0 then online.list_wanted = true end
end

-- A one-player Match ended with `points` after `seconds`. The best that hasn't been posted is kept, also for a
-- player who has yet to agree.
---@param online Online
---@param saved Saved
---@param points integer
---@param seconds integer
function Online.match_finished(online, saved, points, seconds)
  online.posted = nil
  if points > saved.unposted.points then
    saved.unposted = { points = points, seconds = seconds }
    Saved.store(saved)
  end
  Online.hurry(online)
end

-- The player signs with `letters`: from now on their Points are posted.
---@param online Online
---@param saved Saved
---@param letters string
function Online.sign(online, saved, letters)
  Identity.sign(saved.identity, letters)
  Saved.store(saved)
  Online.hurry(online)
end

-- The player stops posting: their entry goes, and so do the Points that weren't posted yet.
---@param online Online
---@param saved Saved
function Online.leave(online, saved)
  Identity.leave(saved.identity)
  saved.unposted, online.posted = Saved.nothing_unposted(), nil
  Saved.store(saved)
  Online.hurry(online)
end

-- The player's own place in the top 10 or below it, for as long as they post.
---@param online Online
---@param saved Saved
---@return Online.Standing?
function Online.own(online, saved)
  return saved.identity.posting and online.board and online.board.own or nil
end

return Online
