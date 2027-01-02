-- The kinds of Pick-up, in the order the Playground and the Help go through them, with the rule of each. How each looks
-- is in src/pickup_view.lua. An entry has:
--
--   key      its name in code
--   name     what the player reads, in the Playground's notice and in the Help
--   help     what it does, for the Help: one or two lines of up to 38 letters, any number taken from the rules
--   start    (session, player, ball, events) what it does as `player` collects it with `ball`, if anything then.
--            A player who already has it gets nothing more
--   stop     (session, player) what undoes that, as it's used up or the Rally ends
--   instant  true if it does all it does at once, so that no one ever has it
--
-- One that only changes another rule needs neither `start` nor `stop`: that rule asks
-- `session.pickups:has(player, key)`, and `use` takes it away.

local Catch = require("src.catch")
local Court = require("src.court")
local Match = require("src.match")
local Measures = require("src.measures")
local split = require("src.split")

local LONGER = 1.5 -- a Long Paddle's length, in usual ones

---@class PickupKind
---@field key string
---@field name string
---@field help string[]
---@field start? fun(session: Session, player: integer, ball: Ball, events: table[])
---@field stop? fun(session: Session, player: integer)
---@field instant? boolean

---@type PickupKind[]
return {
  -- It closes its player's end for one Shield save: src/court.lua's `shield_save`.
  {
    key = "shield", name = "Shield",
    help = { "Your end is closed behind your Paddle:", "it sends back one Ball you miss." },
  },

  -- It makes its player's next Plain Return a Catch: src/court.lua's `catch`, and src/catch.lua.
  {
    key = "magnet", name = "Magnet",
    help = { "Your next Plain Return is a Catch: aim", ("and let go with Fire in %g seconds."):format(Catch.TIME) },
  },

  -- The Court and the CPU opponent ask the Paddle how long it is, so nothing else changes.
  {
    key = "long_paddle", name = "Long Paddle",
    help = { "Your Paddle is half as long again", "until the Rally ends." },
    start = function(session, player)
      local paddle = session.paddles[player]
      paddle:resize(Measures.PADDLE_HALF_H * LONGER)
      Court.grown_over(paddle, session.balls)
    end,
    stop = function(session, player) session.paddles[player]:resize(Measures.PADDLE_HALF_H) end,
  },

  -- It makes the Ball two: src/split.lua. What becomes of them is the Session's.
  {
    key = "split", name = "Split", instant = true, start = split,
    help = { "The Ball becomes two, both flying at", ("your opponent. A Lost Ball: %d Points."):format(Match.LOST_BALL_BONUS) },
  },
}
