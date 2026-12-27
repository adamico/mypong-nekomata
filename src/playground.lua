-- The Playground's own controls: what each does to the run, `State` in the game. It uses the run's
-- `session`, `cpu_sides` and `saved`, and keeps `show_hitboxes` there. The rules behind them are the
-- Session's.

local Adaptive = require("src.adaptive")
local CpuLabel = require("src.cpu_label")
local CpuSides = require("src.cpu_sides")
local Saved = require("src.saved")

local Playground = {}

-- Who plays a side next.
local NEXT = { player = "cpu", cpu = "empty", empty = "player" }
local COLOURS = { "CYAN", "ORANGE" }

---@class Playground.Outcome
---@field notice? string   to show over the Court
---@field changed? boolean something in `saved` changed, still to be stored
---@field scene? string    the scene to go to

---@return Playground.Outcome
local function switch_side(run, player)
  local who = NEXT[run.session.sides[player]]
  run.session:change_hands(player, who)
  run.cpu_sides:change_hands(player, who)
  return { notice = COLOURS[player] .. ": " .. who:upper() }
end

---@return Playground.Outcome
local function speed_up(run, by)
  local rally = run.session.rally
  run.session:set_steps(rally.steps + by)
  return { notice = ("SPEED %g"):format(rally.steps) .. (rally:smashes_stagger() and ": SMASHES STAGGER" or "") }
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
    local session = run.session
    Saved.change_cpu_level(run.saved, 1)
    run.cpu_sides = CpuSides.new({
      kind = session.kind, sides = session.sides, level = run.saved.cpu_level, adaptive = Adaptive.new(run.saved.adaptive),
      random = session.random,
    })
    return { notice = "CPU: " .. CpuLabel.name(run.saved.cpu_level), changed = true }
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
