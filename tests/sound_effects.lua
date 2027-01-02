-- That every Sound effect has its versions and its pick, and plays.

local Effects = require("sounds.effects")
local MadeUpRally = require("sounds.made_up_rally")
local Picks = require("sounds.picks")
local T = require("tests.support")

local tests = {}

tests["a Plain Return's pitch rises with each Speed step"] = function()
  local serve_speed = Effects.voice("plain_return", { version = "blip" })
  local faster = Effects.voice("plain_return", { version = "blip", speed_steps = 6 })
  T.near(faster.freq / serve_speed.freq, 2, 1e-9, "six Speed steps up")
end

local ONE_VERSION = { achievement_unlocked = true } -- until #55 makes the others

tests["every Sound effect has at least two versions, and every one of them plays"] = function()
  for _, effect in ipairs(Effects.LIST) do
    T.ok(#effect.versions >= 2 or ONE_VERSION[effect.key], effect.key .. " has a choice of versions")
    for _, version in ipairs(effect.versions) do
      Effects.play(effect.key, { version = version, pan = 1 })
    end
  end
  synth.stop_all()
end

tests["every pick is a version of its Sound effect"] = function()
  local count = 0
  for key, version in pairs(Picks) do
    count = count + 1
    local found = false
    for _, effect in ipairs(Effects.LIST) do
      for _, name in ipairs(effect.versions) do found = found or (effect.key == key and name == version) end
    end
    T.ok(found, ("no Sound effect %s with a version %s"):format(key, version))
  end
  T.equal(count, #Effects.LIST, "picks")
end

tests["a Smash is deeper and louder the further the Paddle was wound up"] = function()
  local last = Effects.voice("smash", { wind_up = 1 })
  for wind_up = 2, 3 do
    local smash = Effects.voice("smash", { wind_up = wind_up })
    T.ok(smash.freq < last.freq, "deeper")
    T.ok(smash.volume > last.volume, "louder")
    last = smash
  end
end

tests["the soundboard's made-up Rally plays every Sound effect"] = function()
  local heard = {}
  for _, cue in ipairs(MadeUpRally) do heard[cue.effect] = true end
  for _, effect in ipairs(Effects.LIST) do T.ok(heard[effect.key], effect.key .. " is missing") end
end

return tests
