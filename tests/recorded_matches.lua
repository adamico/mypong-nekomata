-- Proof that the rules play as in the Omarchy version (ADR-0023): each recording's inputs are
-- replayed, and every step is compared with what that version's own code did. To add a recording,
-- describe it in tools/recorder/matches.js: see there.

local Adaptive = require("src.adaptive")
local CpuSides = require("src.cpu_sides")
local Paddle = require("src.paddle")
local Playground = require("src.playground")
local Rally = require("src.rally")
local Random = require("src.random")
local Recording = require("tests.recording")
local Session = require("src.session")
local T = require("tests.support")

-- How far apart positions, speeds and turns may be. Both languages add and multiply alike, but
-- their sine, cosine and tangents can differ in the last digit, and every Return passes that on.
-- In these recordings it stays under 1e-13. A changed rule shows far above this, and a
-- longer Rally could need more.
local TOLERANCE = 1e-9

local COLOURS = { "cyan", "orange" }

-- What is compared within the tolerance, by the last word of its name. Everything else is exact.
local MEASURES = { x = true, z = true, vx = true, vz = true, rot = true, nx = true, nz = true }

-- How things stand in `session`, under the recordings' names.
local function session_state(session)
  local ball, rally, match = session.balls[1], session.rally, session.match
  local state = {
    phase = session.phase, frozen = session.hitstop > 0,
    serve_to = session.serve_to, pattern = session.backdrop_pattern, serves_left = match and match.serves_left,
    ["ball.x"] = ball.x, ["ball.z"] = ball.z, ["ball.vx"] = ball.vx, ["ball.vz"] = ball.vz,
    ["rally.steps"] = rally.steps, ["rally.length"] = rally.length,
    ["rally.smashed"] = ball.smashed, ["rally.blocked"] = ball.blocked,
  }
  for player, colour in ipairs(COLOURS) do
    local paddle = session.paddles[player]
    state[colour .. ".z"], state[colour .. ".vz"], state[colour .. ".rot"] = paddle.z, paddle.vz, paddle:rot()
    state[colour .. ".returns"] = rally.returns[player]
    if match then state[colour .. ".points"] = match:points()[player] end
  end
  return state
end

-- What the CPU opponent that learns, if there is one, knows by now. In Attract mode, both sides' skills.
local function learnt_state(kind, cpu_sides, state)
  if kind == "attract" then
    for player, colour in ipairs(COLOURS) do state[colour .. ".skill"] = cpu_sides.cpus[player].adaptive.skill end
  end
  local learnt = cpu_sides:learnt()
  if not learnt then return state end
  state["cpu.skill"] = learnt.skill
  for _, counts in pairs(learnt.book) do
    for what, count in pairs(counts) do
      state["cpu." .. what .. ".tries"], state["cpu." .. what .. ".misses"] = count.tries, count.misses
    end
  end
  return state
end

-- What an Adaptive CPU opponent knew when the recording began.
local function known_at_start(recording)
  local state = recording.state
  local function counts(names)
    local found = {}
    for _, what in ipairs(names) do
      found[what] = { tries = state["cpu." .. what .. ".tries"], misses = state["cpu." .. what .. ".misses"] }
    end
    return found
  end
  return Adaptive.new({ skill = state["cpu.skill"], book = {
    shot = counts({ "plain", "smash", "place", "ricochet" }), side = counts({ "up", "down" }),
  } })
end

local function differ(name, actual, expected)
  if not MEASURES[name:match("[^.]+$")] or type(actual) ~= "number" or type(expected) ~= "number" then
    return actual ~= expected
  end
  return not (math.abs(actual - expected) <= TOLERANCE)
end

-- Fails if a value of `expected` or `actual` differs, with the first one by its name.
local function compare(actual, expected, where)
  local first
  local function check(name)
    if (not first or name < first) and differ(name, actual[name], expected[name]) then first = name end
  end
  for name in pairs(expected) do check(name) end
  for name in pairs(actual) do check(name) end
  if not first then return end
  error(("%s%s: expected %s, got %s"):format(where, first, tostring(expected[first]), tostring(actual[first])), 0)
end

-- Fails if a CPU opponent's input isn't the recorded one. In a Smash's hitstop there's none.
local function compare_decisions(session, inputs, recording)
  for player, colour in ipairs(COLOURS) do
    if session.sides[player] == "cpu" and session.hitstop <= 0 then
      local where = ("%s, step %d: %s CPU opponent's "):format(recording.name, recording.at, colour)
      compare(inputs[player], recording.inputs[player], where)
    end
  end
end

-- What plays a recording again. A CPU side's inputs aren't taken from it: its CPU opponent decides them
-- again, on the random numbers it shares with the Session.
local function new_run(recording)
  local setup = recording.setup
  local sides, random = { setup.cyan, setup.orange }, Random.new(setup.seed)
  local cpu_level = setup.level and setup.level + 1
  local cpu_sides = CpuSides.new({
    kind = setup.kind, sides = sides, level = cpu_level, adaptive = known_at_start(recording), random = random,
  })
  return {
    session = Session.new({ kind = setup.kind, sides = sides, random = random, pickups = false }), cpu_sides = cpu_sides,
    saved = { cpu_level = cpu_level },
  }
end

local function step(run, recording)
  for _, control in ipairs(recording.controls) do Playground.control(run, control) end
  local inputs = run.cpu_sides:inputs(run.session, recording.inputs, T.DT)
  compare_decisions(run.session, inputs, recording)
  local events = run.session:step(inputs, T.DT)
  run.cpu_sides:react(events)
  return events
end

-- An event's fields, under the recordings' names: a Paddle is its player's number, and what each
-- player has goes by their colour. The recordings have one Ball, so none of their events says which.
local function flat(event)
  local fields = {}
  for name, value in pairs(event) do
    if name == "paddle" then
      fields.paddle = value.player
    elseif name == "ball" then
      -- only here
    elseif type(value) == "table" then
      for player, colour in ipairs(COLOURS) do fields[colour .. "." .. name] = value[player] end
    else
      fields[name] = value
    end
  end
  return fields
end

local function compare_events(actual, expected, where)
  for i = 1, math.max(#actual, #expected) do
    local got, wanted = actual[i] and flat(actual[i]) or { type = "no event" }, expected[i] or { type = "no event" }
    if got.type ~= wanted.type then
      error(("%sevent %d: expected %s, got %s"):format(where, i, wanted.type, got.type), 0)
    end
    compare(got, wanted, where .. wanted.type .. "'s ")
  end
end

-- Replays a recording, failing at the first step that differs, with the first value that does.
local function replay(name)
  local recording = Recording.open(name)
  local run = new_run(recording)
  while true do
    compare(learnt_state(run.session.kind, run.cpu_sides, session_state(run.session)), recording.state, ("%s, step %d: "):format(name, recording.at))
    if not recording:next() then return end
    local events = step(run, recording)
    compare_events(events, recording.events, ("%s, step %d: "):format(name, recording.at))
  end
end

local tests = {}

for _, name in ipairs(Recording.names()) do
  tests[name .. " plays as in the Omarchy version at every step"] = function() replay(name) end
end

tests["between them, the recordings show every kind of Return, a Stagger, an Ace, an Extra Serve and the end Walls"] = function()
  local seen = {}
  for _, name in ipairs(Recording.names()) do
    local recording = Recording.open(name)
    while recording:next() do
      for _, event in ipairs(recording.events) do
        seen[event.type] = true
        if event.type == "return" then seen[event.kind .. " " .. event.wound] = true end
      end
    end
  end
  for _, what in ipairs({
    "plain 0", "smash 1", "smash 2", "smash 3", "block 0", "side_touch", "stagger", "wall", "ace", "miss", "extra_serve",
    "finished", "end_wall",
  }) do
    T.ok(seen[what], "no recording shows " .. what)
  end
end

tests["between them, the recordings show CPU opponents play every Shot, at every CPU level"] = function()
  local shots, levels = {}, {}
  for _, name in ipairs(Recording.names()) do
    local recording = Recording.open(name)
    local setup = recording.setup
    if setup.level then levels[setup.level] = true end
    while recording:next() do
      for _, event in ipairs(recording.events) do
        if event.paddle and setup[COLOURS[event.paddle]] == "cpu" then shots[event.kind or event.type] = true end
      end
    end
  end
  for _, what in ipairs({ "plain", "smash", "side_touch", "stagger" }) do T.ok(shots[what], "no CPU " .. what) end
  for level = 0, 4 do T.ok(levels[level], "no recording at level " .. level) end
end

tests["the Adaptive recording shows it step up and ease off, and play every Shot"] = function()
  local recording, seen = Recording.open("cpu_adaptive"), {}
  local at_start = known_at_start(recording):kept()
  while recording:next() do
    for _, event in ipairs(recording.events) do
      if event.player then seen[event.type .. " " .. event.player] = true end
    end
  end
  for _, what in ipairs({ "miss 1", "miss 2", "ace 1" }) do T.ok(seen[what], "no " .. what) end
  for shot, count in pairs(at_start.book.shot) do
    T.ok(recording.state["cpu." .. shot .. ".tries"] > count.tries, "it never played: " .. shot)
  end
end

tests["the Attract mode recording shows both sides step up and ease off, from different skills"] = function()
  local recording = Recording.open("attract_mode")
  local before, seen = { recording.state["cyan.skill"], recording.state["orange.skill"] }, {}
  T.ok(math.abs(before[1] - before[2]) > 0.5, "about the same skill")
  while recording:next() do
    for player, colour in ipairs(COLOURS) do
      local skill = recording.state[colour .. ".skill"]
      if skill ~= before[player] then seen[(skill > before[player] and "up " or "down ") .. colour] = true end
      before[player] = skill
    end
  end
  for _, what in ipairs({ "up cyan", "down cyan", "up orange", "down orange" }) do T.ok(seen[what], "never " .. what) end
end

tests["a changed rule fails, naming the recording, the step and the first value that differs"] = function()
  local speed = Paddle.SPEED
  Paddle.SPEED = speed + 0.5
  local ok, message = pcall(replay, "plain_returns")
  Paddle.SPEED = speed
  T.ok(not ok, "a faster Paddle went unnoticed")
  T.ok(message:match("^plain_returns, step %d+: cyan%.vz: expected %-?15, got %-?15%.5$"), message)
end

tests["a lower or higher top speed fails, for the Rally's and for the one set by hand in the Playground"] = function()
  for _, limit in ipairs({ "MAX_DX", "PLAYGROUND_MAX_STEPS" }) do
    for _, by in ipairs({ -0.5, 0.5 }) do
      local real = Rally[limit]
      Rally[limit] = real + by
      local ok, message = pcall(replay, "playground_top_speed")
      Rally[limit] = real
      T.ok(not ok, ("%s %+g went unnoticed"):format(limit, by))
      T.ok(message:match("^playground_top_speed, step %d+: "), message)
    end
  end
end

return tests
