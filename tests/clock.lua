-- How frames become rules steps, and that each press reaches exactly one of them.

local Clock = require("src.clock")
local T = require("tests.support")

local tests = {}

local function idle() return { dir = 0, fire = false } end

-- Runs `clock` for one frame with these inputs, cyan's only unless `orange` is given; returns the
-- inputs each step was given.
local function frame(clock, dt, cyan, orange)
  local seen = {}
  clock:advance(dt, { cyan, orange or idle() }, function(inputs) table.insert(seen, { inputs[1], inputs[2] }) end)
  return seen
end

-- What the steps of some frames saw of one of cyan's fields, in order.
local function cyan_saw(frames, field)
  local values = {}
  for _, steps in ipairs(frames) do
    for _, inputs in ipairs(steps) do table.insert(values, inputs[1][field]) end
  end
  return values
end

tests["the rules step 120 times a second, whatever the frame rate"] = function()
  for _, fps in ipairs({ 24, 30, 60, 75, 120, 144, 240 }) do
    local clock, steps = Clock.new(), 0
    for _ = 1, fps * 5 do steps = steps + #frame(clock, 1 / fps, idle()) end
    T.near(steps, 600, 1, "steps in 5 seconds at " .. fps .. " fps")
  end
end

tests["every step is a 120th of a second"] = function()
  Clock.new():advance(1 / 30, { idle(), idle() }, function(_, dt) T.equal(dt, 1 / 120) end)
end

tests["a long frame is worth a tenth of a second at most"] = function()
  local clock = Clock.new()
  T.near(#frame(clock, 5, idle()), 12, 1)
  T.ok(#frame(clock, 1 / 120, idle()) <= 2, "nothing left over for the next frame")
end

tests["the blend is how far the frame is into the next step"] = function()
  local clock = Clock.new()
  frame(clock, 1.25 / 120, idle())
  T.near(clock:blend(), 0.25, 1e-9)
  frame(clock, 0.5 / 120, idle())
  T.near(clock:blend(), 0.75, 1e-9)
end

tests["a key tapped between two steps reaches the next one, and only that one"] = function()
  local clock, short = Clock.new(), 0.3 / 120
  local frames = {
    frame(clock, short, idle()),
    frame(clock, short, { dir = 1, fire = false }),
    frame(clock, short, idle()),
    frame(clock, 3 / 120, idle()),
  }
  T.equal(#frames[1] + #frames[2] + #frames[3], 0, "steps before the last frame")
  T.same_list(cyan_saw(frames, "dir"), { 1, 0, 0 })
end

tests["Fire let go and pressed again between two steps is seen as both"] = function()
  local clock, short = Clock.new(), 0.3 / 120
  local frames = {
    frame(clock, 1 / 120, { dir = 0, fire = true }),
    frame(clock, short, idle()),
    frame(clock, short, { dir = 0, fire = true }),
    frame(clock, 3 / 120, { dir = 0, fire = true }),
  }
  T.same_list(cyan_saw(frames, "fire"), { true, false, true, true })
end

tests["a key held for several steps stays held, as one press"] = function()
  local clock = Clock.new()
  local frames = { frame(clock, 3 / 120, { dir = 0, fire = true }), frame(clock, 2 / 120, idle()) }
  T.same_list(cyan_saw(frames, "fire"), { true, true, true, false, false })
end

tests["one player's tap doesn't hold up the other's input"] = function()
  local clock, short = Clock.new(), 0.3 / 120
  frame(clock, short, { dir = 1, fire = false })
  frame(clock, short, idle())
  local steps = frame(clock, 1 / 120, idle(), { dir = -1, fire = false })
  T.equal(steps[1][1].dir, 1, "cyan")
  T.equal(steps[1][2].dir, -1, "orange")
end

tests["a mouse aim that moves between two steps is seen where it is now"] = function()
  local clock, short = Clock.new(), 0.3 / 120
  for aim = 1, 3 do frame(clock, short, { dir = 0, fire = false, aim = aim }) end
  T.equal(frame(clock, short, { dir = 0, fire = false, aim = 4 })[1][1].aim, 4)
end

return tests
