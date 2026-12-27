-- Who the player is on the online leaderboard: whether they post, the letters they sign with, and the id the
-- server knows them by. It's plain data, kept in `State.saved.identity`, and it's up to the caller to store it.
-- src/online.lua sends it.

---@class Identity
---@field posting boolean the player agreed to post their Points
---@field letters? string three, from A to Z
---@field id? string 32 hexadecimal digits that work as a password for their entry: never show or log it
---@field refused? string the last letters the server refused
---@field waiting? "letters"|"remove" what the server has yet to hear: other letters, or that the entry must go
local Identity = {}

local LETTERS = "^[A-Z][A-Z][A-Z]$"
local ID_BYTES = 16
local ID = "^" .. ("[0-9a-f]"):rep(ID_BYTES * 2) .. "$"

---@return boolean
function Identity.are_letters(value)
  return type(value) == "string" and value:match(LETTERS) ~= nil
end

-- The identity saved, whatever that is. What can't be right is dropped: no one posts without an id and letters.
---@return Identity
function Identity.from(raw)
  local found = type(raw) == "table" and raw or {}
  local id = type(found.id) == "string" and found.id:match(ID) or nil
  local letters = Identity.are_letters(found.letters) and found.letters or nil
  local posting = found.posting == true and id ~= nil and letters ~= nil
  local waiting = id and (found.waiting == "remove" or posting and found.waiting == "letters") and found.waiting or nil
  return {
    posting = posting, letters = letters, id = id, waiting = waiting,
    refused = Identity.are_letters(found.refused) and found.refused or nil,
  }
end

-- The system's own random bytes where it has some: Lua's follow from the time, and two players could get the same.
local function random_bytes()
  local file = io and io.open("/dev/urandom", "rb")
  local bytes = file and file:read(ID_BYTES)
  if file then file:close() end
  if bytes and #bytes == ID_BYTES then return bytes end
  return string.pack("<i8d", math.random(0), os.time() + os.clock())
end

local function new_id()
  return (random_bytes():gsub(".", function(byte) return ("%02x"):format(byte:byte()) end))
end

-- The player signs with `letters`, and posts from now on. Other letters than before wait for the server, unless
-- the entry must go first.
---@param identity Identity
---@param letters string
function Identity.sign(identity, letters)
  if identity.posting and letters ~= identity.letters then identity.waiting = identity.waiting or "letters" end
  identity.id = identity.id or new_id()
  identity.posting, identity.letters = true, letters
end

-- The player stops posting: their entry must go.
---@param identity Identity
function Identity.leave(identity)
  identity.posting, identity.waiting = false, "remove"
end

---@param identity Identity
function Identity.has_refused_letters(identity)
  return identity.posting and identity.letters == identity.refused
end

-- Whether Points can go out: not before the player agreed, nor under letters the server refuses.
---@param identity Identity
function Identity.can_post(identity)
  return identity.posting and not Identity.has_refused_letters(identity)
end

return Identity
