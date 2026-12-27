-- Proof that the rules play as in the Omarchy version (ADR-0017): each recording's inputs are
-- replayed, and every step is compared with what that version's own code did. To add a recording,
-- describe it in tools/recorder/matches.js: see there.

local CourtReplay = require("tests.court_replay")
local Paddle = require("src.paddle")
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

-- How the Ball, the Paddles and the Rally of `rules` stand, under the recordings' names.
local function pieces_state(rules)
  local ball, rally = rules.ball, rules.rally
  local state = {
    ["ball.x"] = ball.x, ["ball.z"] = ball.z, ["ball.vx"] = ball.vx, ["ball.vz"] = ball.vz,
    ["rally.steps"] = rally.steps, ["rally.length"] = rally.length,
    ["rally.smashed"] = rally.smashed, ["rally.blocked"] = rally.blocked,
  }
  for player, colour in ipairs(COLOURS) do
    local paddle = rules.paddles[player]
    state[colour .. ".z"], state[colour .. ".vz"], state[colour .. ".rot"] = paddle.z, paddle.vz, paddle:rot()
    state[colour .. ".returns"] = rally.returns[player]
  end
  return state
end

local function session_state(session)
  local state, points = pieces_state(session), session.match:points()
  state.phase, state.frozen = session.phase, session.hitstop > 0
  state.serve_to, state.pattern = session.serve_to, session.backdrop_pattern
  state.serves_left = session.match.serves_left
  for player, colour in ipairs(COLOURS) do state[colour .. ".points"] = points[player] end
  return state
end

local function session_replay(recording)
  local setup = recording.setup
  local session = Session.new({
    kind = setup.kind, sides = { setup.cyan, setup.orange }, random = Random.new(setup.seed),
  })
  return {
    step = function(_, inputs) return session:step(inputs, T.DT) end,
    state = function() return session_state(session) end,
    expected_state = function() return recording.state end,
    expected_events = function() return recording.events end,
  }
end

-- Until the Session can run a Playground (#8).
local function playground_replay(recording)
  local run = CourtReplay.new(recording)
  run.state = pieces_state
  return run
end

-- What replays each kind of Session.
local REPLAYS = { match = session_replay, playground = playground_replay }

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

-- An event's fields, under the recordings' names: a Paddle is its player's number, and what each
-- player has goes by their colour.
local function flat(event)
  local fields = {}
  for name, value in pairs(event) do
    if name == "paddle" then
      fields.paddle = value.player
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
  local run = REPLAYS[recording.setup.kind](recording)
  while true do
    compare(run:state(), run:expected_state(), ("%s, step %d: "):format(name, recording.at))
    if not recording:next() then return end
    local events = run:step(recording.inputs)
    compare_events(events, run:expected_events(), ("%s, step %d: "):format(name, recording.at))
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

tests["a changed rule fails, naming the recording, the step and the first value that differs"] = function()
  local speed = Paddle.SPEED
  Paddle.SPEED = speed + 0.5
  local ok, message = pcall(replay, "plain_returns")
  Paddle.SPEED = speed
  T.ok(not ok, "a faster Paddle went unnoticed")
  T.ok(message:match("^plain_returns, step %d+: cyan%.vz: expected %-?15, got %-?15%.5$"), message)
end

return tests
