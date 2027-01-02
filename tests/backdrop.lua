-- How the Backdrop moves and which Backdrop pattern shows.

local Backdrop = require("src.backdrop")
local Random = require("src.random")
local Session = require("src.session")
local T = require("tests.support")

local IDLE = { dir = 0, fire = false }
local FRAME = 1 / 60

local tests = {}

local function new_match()
  return Session.new({ kind = "match", sides = { "player", "player" }, random = Random.new(1), pickup_random = Random.new(1) })
end

-- Runs `session` and its Backdrop until the phase is `phase`.
local function play_until(phase, session, backdrop)
  for _ = 1, 60 * 20 do
    if session.phase == phase then return end
    for _ = 1, 2 do session:step({ IDLE, IDLE }, T.DT) end
    Backdrop.update(backdrop, session, FRAME)
  end
  error("never reached " .. phase, 2)
end

-- How many frames of its pattern the Backdrop goes through in the next `seconds`, the Session held as it is.
local function frames_in(seconds, backdrop, session)
  local gone = 0
  for _ = 1, seconds * 60 do
    local before = backdrop.frame
    Backdrop.update(backdrop, session, FRAME)
    gone = gone + (backdrop.frame - before) % Backdrop.FRAMES
  end
  return gone
end

tests["the Backdrop is still while the Ball waits to be served"] = function()
  local session, backdrop = new_match(), Backdrop.new()
  play_until("serve", session, backdrop)
  T.equal(frames_in(0.5, backdrop, session), 0)
  play_until("rally", session, backdrop)
  T.ok(frames_in(0.5, backdrop, session) > 0, "it moves once the Ball is served")
end

tests["the Backdrop moves faster as the Rally speeds up"] = function()
  local session, backdrop = new_match(), Backdrop.new()
  play_until("rally", session, backdrop)
  -- The Omarchy version's: a frame lasts 0.32 seconds, then 0.16 from one Speed step and 0.08 from three.
  for _, speed in ipairs({ { 0, 3.125 }, { 1, 6.25 }, { 3, 12.5 } }) do
    session.rally:set_steps(speed[1])
    frames_in(4, backdrop, session) -- it takes a moment to get there
    T.near(frames_in(2, backdrop, session) / 2, speed[2], 0.01, "frames a second at Speed step " .. speed[1])
  end
end

tests["each Serve fades a new pattern in, from its first frame"] = function()
  local session, backdrop = new_match(), Backdrop.new()
  play_until("rally", session, backdrop)
  local last = backdrop.pattern
  T.ok(backdrop.strength > 0.9, "the first pattern is in by its Serve")
  play_until("serve", session, backdrop)
  T.ok(backdrop.pattern ~= last, "another pattern")
  T.ok(backdrop.strength < 0.1, "it starts faint")
  T.ok(backdrop.frame < 0.5, "it starts again")
end

tests["the Backdrop fades out once the Match is over"] = function()
  local session, backdrop = new_match(), Backdrop.new()
  play_until("rally", session, backdrop)
  session.finished = true
  frames_in(2, backdrop, session)
  T.near(backdrop.strength, 0, 0.01)
end

return tests
