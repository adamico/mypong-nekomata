-- The Playground's own controls: what each does to the run, `State` in the game. It uses the run's
-- `session`, `cpu_sides` and `saved`, and keeps `show_hitboxes` there. The rules behind them are the
-- Session's.

local CpuLabel = require("src.cpu_label")
local CpuSides = require("src.cpu_sides")
local KINDS = require("src.pickup_kinds")
local PLAYER_NAMES = require("src.player_names")
local Saved = require("src.saved")

local Playground = {}

-- Who plays a side next.
local NEXT = { player = "cpu", cpu = "empty", empty = "player" }

---@class Playground.Outcome
---@field notice? string   to show over the Court
---@field changed? boolean something in `saved` changed, still to be stored
---@field scene? string    the scene to go to

---@return Playground.Outcome
local function switch_side(run, player)
  local who = NEXT[run.session.sides[player]]
  run.session:change_hands(player, who)
  run.cpu_sides:change_hands(player, who)
  return { notice = PLAYER_NAMES[player] .. ": " .. who:upper() }
end

---@return Playground.Outcome
local function speed_up(run, by)
  local rally = run.session.rally
  run.session:set_steps(rally.steps + by)
  return { notice = ("SPEED %g"):format(rally.steps) .. (rally:smashes_stagger() and ": SMASHES STAGGER" or "") }
end

-- The kind after the one chosen: each in turn, then none.
---@return PickupKind?
local function next_pickup(chosen)
  if not chosen then return KINDS[1] end
  for i, kind in ipairs(KINDS) do
    if kind.key == chosen then return KINDS[i + 1] end
  end
end

-- What each control does, by the name src/controls.lua gives it.
---@type table<string, fun(run: table): Playground.Outcome>
local CONTROLS = {
  cyan_side = function(run) return switch_side(run, 1) end,
  orange_side = function(run) return switch_side(run, 2) end,
  serve_again = function(run)
    run.session:serve_again()
    return {}
  end,
  faster = function(run) return speed_up(run, 1) end,
  slower = function(run) return speed_up(run, -1) end,
  cpu_level = function(run)
    Saved.change_cpu_level(run.saved, 1)
    run.cpu_sides = CpuSides.from_saved(run.session, run.saved)
    return { notice = "CPU: " .. CpuLabel.name(run.saved.cpu_level), changed = true }
  end,
  pickup = function(run)
    local kind = next_pickup(run.session.pickups.chosen)
    run.session:choose_pickup(kind and kind.key)
    return { notice = "PICK-UP: " .. (kind and kind.name:upper() or "NONE") }
  end,
  hitboxes = function(run)
    run.show_hitboxes = not run.show_hitboxes
    return { notice = run.show_hitboxes and "HITBOXES ON" or "HITBOXES OFF" }
  end,
  title = function() return { scene = "title" } end,
}

---@return Playground.Outcome
function Playground.control(run, control)
  return CONTROLS[control](run)
end

return Playground
