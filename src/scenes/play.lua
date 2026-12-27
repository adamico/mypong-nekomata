-- A Session being played: `State.setup` says its kind and who plays each side. Entering starts
-- a new one, and a Match that finishes goes to its end screen.

local Backdrop = require("src.backdrop")
local Clock = require("src.clock")
local Controls = require("src.controls")
local Feedback = require("src.feedback")
local Hud = require("src.hud")
local Impact = require("src.impact")
local Random = require("src.random")
local Session = require("src.session")
local View = require("src.view")

local Play = {}

function Play.enter(state)
  local random = Random.new(math.random(0, 0xffffffff))
  state.session = Session.new({ kind = state.setup.kind, sides = state.setup.sides, random = random })
  state.clock, state.hud, state.feedback = Clock.new(), Hud.new(), Feedback.new()
  state.impact = Impact.new()
  state.backdrop = Backdrop.new()
  state.result = nil
end

function Play.update(state, dt)
  local session = state.session
  state.clock:advance(dt, Controls.read(), function(inputs, step)
    local events = session:step(inputs, step)
    Feedback.react(state.feedback, events, session)
    Impact.react(state.impact, events, session)
    for _, event in ipairs(events) do
      if event.type == "finished" then state.result = event end
    end
  end)
  Feedback.update(state.feedback, dt)
  Impact.update(state.impact, dt)
  Backdrop.update(state.backdrop, session, dt)
  Hud.update(state.hud, session, dt)
  if state.result then return "match_end" end
end

-- From the back to the front. The end screen draws over it too.
function Play.draw(state)
  local session, blend = state.session, state.clock:blend()
  Backdrop.draw(state.backdrop, state.time)
  View.draw_net(session)
  Hud.draw_on_floor(session)
  Impact.draw_under(state.impact, state.time)
  View.draw_pieces(session, state.impact.paddles, blend, state.time)
  Impact.draw_over(state.impact)
  Feedback.draw(state.feedback)
  Hud.draw_over(state.hud, session, blend)
end

return Play
