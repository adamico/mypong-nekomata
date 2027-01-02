-- A Session being played: `State.setup` says its kind and who plays each side. Entering starts
-- a new one, and a Match that finishes goes to its end screen.

local AchievementBook = require("src.achievement_book")
local AchievementPopup = require("src.achievement_popup")
local AchievementRules = require("src.achievement_rules")
local Backdrop = require("src.backdrop")
local Clock = require("src.clock")
local Controls = require("src.controls")
local CpuLabel = require("src.cpu_label")
local CpuProgress = require("src.cpu_progress")
local CpuSides = require("src.cpu_sides")
local Effects = require("sounds.effects")
local Feedback = require("src.feedback")
local Flick = require("src.flick")
local Hud = require("src.hud")
local Hitboxes = require("src.hitboxes")
local Impact = require("src.impact")
local Leaderboard = require("libraries.leaderboard")
local Mouse = require("src.mouse")
local PickupView = require("src.pickup_view")
local Playground = require("src.playground")
local PlaygroundHud = require("src.playground_hud")
local Random = require("src.random")
local Saved = require("src.saved")
local Session = require("src.session")
local View = require("src.view")

local Play = {}

function Play.enter(state)
  local setup = state.setup
  local options = {
    kind = setup.kind, sides = setup.sides, random = Random.new(math.random(0, 0xffffffff)),
    pickup_random = Random.new(math.random(0, 0xffffffff)),
  }
  state.cpu_sides = CpuSides.from_saved(options, state.saved) -- before the Session: see there
  state.session = Session.new(options)
  state.achievement_rules = AchievementRules.new(state.session)
  AchievementPopup.enter(state)
  state.clock, state.hud = Clock.new(), Hud.new()
  state.feedback = Feedback.new({ silent = setup.kind == "attract" })
  state.mouse, state.flick = Mouse.new(state.saved.mouse_player), Flick.new()
  state.impact = Impact.new()
  state.backdrop, state.playground_hud = Backdrop.new(), PlaygroundHud.new()
  state.result, state.new_highscore, state.seconds_played = nil, false, 0
end

-- However it's left, by the pause menu in mid-Rally too.
function Play.exit(state)
  if AchievementBook.keep_counts(state) then Saved.store(state.saved) end
end

-- The Match is over: its result, the Highscore if it's a new one, and the Points to post online. Returns whether
-- `state.saved` changed, which is still to be stored.
local function finish(state, event)
  state.result = event
  state.new_highscore = Saved.beat_highscore(state.saved, event.highscore)
  if event.highscore then
    Leaderboard.post(state.online, { score = event.highscore, seconds = math.floor(state.seconds_played) })
  end
  return state.new_highscore
end

-- The Playground's own controls. Returns the scene to go to, if any.
local function use_playground_controls(state)
  for _, control in ipairs(Controls.playground(state.devices)) do
    local outcome = Playground.control(state, control)
    if outcome.notice then Feedback.notice(state.feedback, outcome.notice) end
    if outcome.changed then Saved.store(state.saved) end
    if outcome.scene then
      Effects.play("menu_back")
      return outcome.scene
    end
  end
end

function Play.update(state, dt)
  local session, playground = state.session, state.session.kind == "playground"
  local left_for = playground and use_playground_controls(state)
  if left_for then return left_for end
  state.clock:advance(dt, Controls.read(state.devices, session.sides, state.mouse, session.paddles), function(inputs, step)
    state.seconds_played = state.seconds_played + step
    inputs = state.flick:inputs(session, inputs)
    local events = session:step(state.cpu_sides:inputs(session, inputs, step), step)
    Feedback.react(state.feedback, events, session)
    Impact.react(state.impact, events, session)
    local has_learnt, has_earned = CpuProgress.react(state, events), AchievementBook.react(state, events)
    local is_changed = has_learnt or has_earned
    for _, event in ipairs(events) do
      if event.type == "finished" then is_changed = finish(state, event) or is_changed end
    end
    if is_changed then Saved.store(state.saved) end -- once for all that the step changed
  end)
  Feedback.update(state.feedback, dt)
  Impact.update(state.impact, dt)
  Backdrop.update(state.backdrop, session, dt)
  Hud.update(state.hud, session, dt)
  AchievementPopup.update(state, dt, session:until_serve())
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
  PickupView.draw(session, state.time)
  -- In a Smash's hitstop nothing moves, the trails neither.
  Impact.draw_under(state.impact, session.hitstop > 0 and 1 or blend, state.time)
  View.draw_pieces(session, state.impact.paddles, blend, state.time)
  Impact.draw_over(state.impact)
  if playground and state.show_hitboxes then Hitboxes.draw(session) end
  Feedback.draw(state.feedback)
  Hud.draw_over(state.hud, session, blend)
  if playground then PlaygroundHud.draw_around(session, state.saved.cpu_level, state.devices) else CpuLabel.draw(state.cpu_sides) end
  if state.scene == "play" then AchievementPopup.draw_on_court(state) end -- the end screen has its own place for it
end

return Play
