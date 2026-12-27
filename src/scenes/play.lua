-- A Session being played: `State.setup` says its kind and who plays each side. Entering starts
-- a new one, and a Match that finishes goes to its end screen.

local Adaptive = require("src.adaptive")
local Backdrop = require("src.backdrop")
local Clock = require("src.clock")
local Controls = require("src.controls")
local CpuLabel = require("src.cpu_label")
local CpuProgress = require("src.cpu_progress")
local CpuSides = require("src.cpu_sides")
local Feedback = require("src.feedback")
local Flick = require("src.flick")
local Hud = require("src.hud")
local Hitboxes = require("src.hitboxes")
local Impact = require("src.impact")
local Mouse = require("src.mouse")
local Playground = require("src.playground")
local PlaygroundHud = require("src.playground_hud")
local Random = require("src.random")
local Saved = require("src.saved")
local Session = require("src.session")
local View = require("src.view")

local Play = {}

function Play.enter(state)
  local setup, random = state.setup, Random.new(math.random(0, 0xffffffff))
  state.cpu_sides = CpuSides.new({
    kind = setup.kind, sides = setup.sides, level = state.saved.cpu_level, adaptive = Adaptive.new(state.saved.adaptive),
    random = random,
  })
  state.session = Session.new({ kind = setup.kind, sides = setup.sides, random = random })
  state.clock, state.hud = Clock.new(), Hud.new()
  state.feedback = Feedback.new({ silent = setup.kind == "attract" })
  state.mouse, state.flick = Mouse.new(state.saved.mouse_player), Flick.new()
  state.impact = Impact.new()
  state.backdrop, state.playground_hud = Backdrop.new(), PlaygroundHud.new()
  state.result, state.new_highscore = nil, false
end

-- The Match is over: its result, and the Highscore if it's a new one.
local function finish(state, event)
  state.result = event
  state.new_highscore = Saved.beat_highscore(state.saved, event.highscore)
  if state.new_highscore then Saved.store(state.saved) end
end

-- The Playground's own controls. Returns the scene to go to, if any.
local function use_playground_controls(state)
  for _, control in ipairs(Controls.playground()) do
    local outcome = Playground.control(state, control)
    if outcome.notice then Feedback.notice(state.feedback, outcome.notice) end
    if outcome.changed then Saved.store(state.saved) end
    if outcome.scene then return outcome.scene end
  end
end

function Play.update(state, dt)
  local session, playground = state.session, state.session.kind == "playground"
  local left_for = playground and use_playground_controls(state)
  if left_for then return left_for end
  state.clock:advance(dt, Controls.read(session.sides, state.mouse), function(inputs, step)
    inputs = state.flick:inputs(session, inputs)
    local events = session:step(state.cpu_sides:inputs(session, inputs, step), step)
    Feedback.react(state.feedback, events, session)
    Impact.react(state.impact, events, session)
    CpuProgress.react(state, events)
    for _, event in ipairs(events) do
      if event.type == "finished" then finish(state, event) end
    end
  end)
  Feedback.update(state.feedback, dt)
  Impact.update(state.impact, dt)
  Backdrop.update(state.backdrop, session, dt)
  Hud.update(state.hud, session, dt)
  if playground then PlaygroundHud.update(state.playground_hud, session, dt) end
  if state.result then return "match_end" end
end

-- From the back to the front. The end screen draws over it too.
function Play.draw(state)
  local session, blend = state.session, state.clock:blend()
  local playground = session.kind == "playground"
  Backdrop.draw(state.backdrop, state.time)
  View.draw_net(session)
  Hud.draw_on_floor(session)
  if playground then PlaygroundHud.draw_on_floor(state.playground_hud, session) end
  Impact.draw_under(state.impact, state.time)
  View.draw_pieces(session, state.impact.paddles, blend, state.time)
  Impact.draw_over(state.impact)
  if playground and state.show_hitboxes then Hitboxes.draw(session) end
  Feedback.draw(state.feedback)
  Hud.draw_over(state.hud, session, blend)
  if playground then PlaygroundHud.draw_around(session, state.saved.cpu_level) else CpuLabel.draw(state.cpu_sides) end
end

return Play
