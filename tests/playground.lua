-- What each of the Playground's controls does. The rules behind them are in tests/session_playground.lua.

local Adaptive = require("src.adaptive")
local CpuLevels = require("src.cpu_levels")
local CpuSides = require("src.cpu_sides")
local KINDS = require("src.pickup_kinds")
local Playground = require("src.playground")
local Random = require("src.random")
local Session = require("src.session")
local T = require("tests.support")

local DT = T.DT
local CYAN, ORANGE = T.CYAN, T.ORANGE
local IDLE = { dir = 0, fire = false }

local tests = {}

-- A Playground as it starts from the title, with what its controls change.
local function new_run(cpu_level)
  local random = Random.new(3)
  local session = Session.new({ kind = "playground", sides = { "player", "cpu" }, random = random, pickup_random = Random.new(1) })
  local saved = { highscore = 120, cpu_level = cpu_level or 2 }
  return {
    session = session, saved = saved,
    cpu_sides = CpuSides.new({ kind = session.kind, sides = session.sides, level = saved.cpu_level, random = random }),
  }
end

local function step(run, seconds)
  local seen = {}
  for _ = 1, seconds / DT do
    for _, event in ipairs(run.session:step(run.cpu_sides:inputs(run.session, { IDLE, IDLE }, DT), DT)) do
      seen[event.type] = true
    end
  end
  return seen
end

tests["a side goes from a player to the CPU opponent, to empty, and back to a player"] = function()
  local run, notices, sides = new_run(), {}, {}
  for i = 1, 3 do
    notices[i] = Playground.control(run, "cyan_side").notice
    sides[i] = run.session.sides[CYAN]
  end
  T.same_list(sides, { "cpu", "empty", "player" })
  T.same_list(notices, { "CYAN: CPU", "CYAN: EMPTY", "CYAN: PLAYER" })
  T.equal(Playground.control(run, "orange_side").notice, "ORANGE: EMPTY")
  T.equal(run.session.sides[ORANGE], "empty")
end

tests["the CPU opponent plays a side only from when it's given it until it's taken away"] = function()
  local run = new_run()
  step(run, 3)
  T.equal(run.session.paddles[CYAN].z, 0, "a player who presses nothing")
  Playground.control(run, "cyan_side")
  step(run, 6)
  local z = run.session.paddles[CYAN].z
  T.ok(z ~= 0, "the CPU opponent moves it")
  Playground.control(run, "cyan_side")
  Playground.control(run, "cyan_side")
  step(run, 3)
  T.equal(run.session.paddles[CYAN].z, z, "a player again")
end

tests["giving a side to the CPU opponent leaves the other side's in the middle of its plan"] = function()
  local run = new_run()
  local orange = run.cpu_sides.cpus[ORANGE]
  Playground.control(run, "cyan_side")
  T.equal(run.cpu_sides.cpus[ORANGE], orange)
end

tests["the CPU level goes round, for the CPU opponents already playing and to be kept"] = function()
  local run = new_run(2)
  local outcome = Playground.control(run, "cpu_level")
  T.equal(outcome.notice, "CPU: PRO")
  T.ok(outcome.changed, "it's to be saved")
  T.equal(run.saved.cpu_level, 3)
  T.equal(run.cpu_sides.cpus[ORANGE].level, 3)
end

tests["the speed goes up and down a Speed step at a time, telling when Smashes Stagger"] = function()
  local run, notices = new_run(), {}
  for i, control in ipairs({ "faster", "faster", "faster", "slower" }) do
    notices[i] = Playground.control(run, control).notice
  end
  T.same_list(notices, { "SPEED 1", "SPEED 2", "SPEED 3: SMASHES STAGGER", "SPEED 2" })
  run.session.rally:set_steps(1.5)
  T.equal(Playground.control(run, "faster").notice, "SPEED 2.5", "after a Smash's half step")
end

tests["serving again sets the speed back to a Serve's"] = function()
  local run = new_run()
  Playground.control(run, "faster")
  Playground.control(run, "serve_again")
  T.equal(run.session.rally.steps, 0)
  T.equal(run.session.phase, "serve")
end

tests["the hitboxes show and hide"] = function()
  local run = new_run()
  T.equal(Playground.control(run, "hitboxes").notice, "HITBOXES ON")
  T.equal(run.show_hitboxes, true)
  T.equal(Playground.control(run, "hitboxes").notice, "HITBOXES OFF")
  T.equal(run.show_hitboxes, false)
end

tests["the Pick-up on the Net goes from none through each kind, and back to none"] = function()
  local run = new_run()
  step(run, 1)
  T.equal(run.session.pickups.waiting, nil, "as it starts")
  for _, kind in ipairs(KINDS) do
    T.equal(Playground.control(run, "pickup").notice, "PICK-UP: " .. kind.name:upper())
    step(run, 2 * DT)
    T.equal(run.session.pickups.waiting.kind, kind.key)
  end
  T.equal(Playground.control(run, "pickup").notice, "PICK-UP: NONE")
  step(run, 2 * DT)
  T.equal(run.session.pickups.waiting, nil)
end

tests["leaving goes to the title"] = function()
  T.equal(Playground.control(new_run(), "title").scene, "title")
end

tests["nothing done in the Playground changes the Highscore"] = function()
  local run, seen = new_run(), {}
  for _, control in ipairs({ "cyan_side", "faster", "serve_again", "orange_side", "cpu_level", "cyan_side", "hitboxes" }) do
    Playground.control(run, control)
    for type in pairs(step(run, 10)) do seen[type] = true end
  end
  T.ok(seen["return"], "a Rally was played")
  T.equal(seen.finished, nil)
  T.equal(run.saved.highscore, 120)
end

tests["the CPU level goes on to Adaptive, which plays there as well as it had learnt to but learns nothing"] = function()
  local run = new_run(#CpuLevels)
  run.saved.adaptive = Adaptive.new({ skill = 3 }):kept()
  T.equal(Playground.control(run, "cpu_level").notice, "CPU: ADAPTIVE")
  T.equal(run.cpu_sides.cpus[ORANGE]:strength().name, CpuLevels[#CpuLevels].name)
  Playground.control(run, "cyan_side")
  T.equal(run.cpu_sides.cpus[CYAN]:strength().name, CpuLevels[#CpuLevels].name, "on a side given to it later")
  local adaptive = run.cpu_sides.cpus[ORANGE].adaptive
  local before = adaptive:kept()
  for _ = 1, 20 / DT do run.cpu_sides:react(run.session:step(run.cpu_sides:inputs(run.session, { IDLE, IDLE }, DT), DT)) end
  T.ok(run.session.rally.length > 0, "they play")
  T.equal(run.cpu_sides:learnt(), nil)
  local after = adaptive:kept()
  T.equal(after.skill, before.skill)
  for shot, count in pairs(after.book.shot) do T.equal(count.tries, before.book.shot[shot].tries, shot) end
  T.equal(Playground.control(run, "cpu_level").notice, "CPU: " .. CpuLevels[1].name)
end

return tests
