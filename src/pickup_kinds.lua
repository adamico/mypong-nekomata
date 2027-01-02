-- The kinds of Pick-up, in the order the Playground and the Help go through them, with the rule of each. How each looks
-- is in src/pickup_view.lua. An entry has:
--
--   key      its name in code
--   start    (session, player, ball, events) what it does as `player` collects it with `ball`, if anything then.
--            A player who already has it gets nothing more
--   stop     (session, player) what undoes that, as it's used up or the Rally ends
--   instant  true if it does all it does at once, so that no one ever has it
--
-- One that only changes another rule needs neither `start` nor `stop`: that rule asks
-- `session.pickups:has(player, key)`, and `use` takes it away.

---@class PickupKind
---@field key string
---@field start? fun(session: Session, player: integer, ball: Ball, events: table[])
---@field stop? fun(session: Session, player: integer)
---@field instant? boolean

---@type PickupKind[]
return {
  -- It closes its player's end for one Shield save: src/court.lua's `shield_save`.
  { key = "shield" },
}
