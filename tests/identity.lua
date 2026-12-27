-- Who the player is on the online leaderboard, and what becomes of damaged save data.

local Identity = require("src.identity")
local T = require("tests.support")

local tests = {}

local ID = ("0123456789abcdef"):rep(2)

tests["no one posts until they sign, and then under an id of their own"] = function()
  local one, other = Identity.from(nil), Identity.from(nil)
  T.equal(Identity.can_post(one), false)
  Identity.sign(one, "NEK")
  Identity.sign(other, "NEK")
  T.equal(Identity.can_post(one), true)
  T.ok(one.id ~= other.id, "two players got the same id")
  local again = Identity.from(one)
  T.equal(again.id, one.id)
  T.equal(again.letters, "NEK")
  T.equal(again.posting, true)
end

tests["without a sound id and letters, no one posts"] = function()
  for _, damaged in ipairs({
    "junk", 5, { posting = true }, { posting = true, id = ID }, { posting = true, letters = "NEK" },
    { posting = true, id = ID, letters = "nek" }, { posting = true, id = "0123", letters = "NEK" },
    { posting = "yes", id = ID, letters = "NEK" },
  }) do
    T.equal(Identity.can_post(Identity.from(damaged)), false)
  end
end

tests["an entry that must go is remembered, and signing again doesn't call that off"] = function()
  local identity = Identity.from({ posting = true, id = ID, letters = "NEK" })
  Identity.leave(identity)
  identity = Identity.from(identity)
  T.equal(identity.waiting, "remove")
  T.equal(Identity.can_post(identity), false)
  Identity.sign(identity, "OMA")
  T.equal(identity.waiting, "remove")
  T.equal(identity.id, ID)
end

tests["the letters a server refused can't be posted under, others can"] = function()
  local identity = Identity.from({ posting = true, id = ID, letters = "NEK", refused = "NEK" })
  T.equal(Identity.can_post(identity), false)
  Identity.sign(identity, "OMA")
  T.equal(Identity.can_post(identity), true)
end

return tests
