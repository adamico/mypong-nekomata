-- One run of play: the one module that runs the rules (ADR-0015). Each step takes both players'
-- inputs and returns what happened as events. It doesn't know who made an input. The Playground is
-- also run by hand between steps: `serve_again`, `set_steps`, `change_hands` and `choose_pickup`.
--
-- The events, by `type`, are the Court's (src/court.lua), except `left`, and:
--   serves_in, paddles_in, ball_in   each in its place, in the Opening; no Serves in the Playground
--   served       towards `side`
--   twist        begun by `paddle`
--   wind_up      of `paddle`'s Twist to its next `step`
--   swing        begun by `paddle`
--   ace, miss    the Ball left past `player`, at `side` and `z`, and each player `earned` Points
--   lost_ball    the same for one of two Balls: the Rally goes on with the other (ADR-0024)
--   extra_serve  the Serve now waiting is one
--   finished     the Match is over: its `winner`, both players' `points`, and `highscore`, the
--                Points to compare with the Highscore, only for a one-player Match
-- An `end_wall` also says which Ball is `gone`, if that left one of two.
-- `ball_in`, `served`, `ace`, `miss` and `lost_ball` say which `ball`, as the Court's events do. Those of the
-- Pick-ups are in src/pickups.lua.

local Ball = require("src.ball")
local Court = require("src.court")
local Match = require("src.match")
local Opening = require("src.opening")
local Paddle = require("src.paddle")
local Pickups = require("src.pickups")
local Rally = require("src.rally")

local SERVE_PAUSE, PLAYGROUND_SERVE_PAUSE, OUT_PAUSE = 1, 0.35, 0.8
-- How long a Smash freezes play: part of the rules, so never the engine's own (ADR-0023).
local SMASH_HITSTOP = 0.03

---@alias Session.Kind "match"|"playground"|"attract"
---@alias Session.Side "player"|"cpu"|"empty" # empty, in the Playground only: no one plays it

---@class Session
---@field kind Session.Kind
---@field sides Session.Side[] who plays each side, cyan's then orange's
---@field phase "opening"|"serve"|"rally"|"out"
---@field phase_left number  seconds until the Serve, or left in the phase, unless it's a Rally
---@field hitstop number     seconds play stays frozen after a Smash
---@field finished boolean   nothing happens any more
---@field opening Opening
---@field balls Ball[]       those in play, or the one waiting for its Serve
---@field paddles Paddle[]   cyan's, then orange's
---@field match? Match       none in the Playground
---@field rally Rally
---@field court Court
---@field pickups Pickups
---@field serve_to integer   the side the next Serve goes to
---@field backdrop_pattern integer 1 to 4, another one for each Serve
---@field random fun(): number numbers from 0 to 1, the only ones the rules use but for the Pick-ups
local Session = {}
Session.__index = Session

Session.BACKDROP_PATTERNS = 4

-- The Backdrop pattern for a Serve: any for the first, then never the same twice running.
local function choose_backdrop(session)
  local last, count = session.backdrop_pattern, Session.BACKDROP_PATTERNS
  if last then
    session.backdrop_pattern = (last + math.floor(session.random() * (count - 1))) % count + 1
  else
    session.backdrop_pattern = math.floor(session.random() * count) + 1
  end
end

-- The Ball waits at the centre for the next Serve.
local function new_serve(session)
  choose_backdrop(session)
  local playground = session.kind == "playground"
  session.phase, session.phase_left = "serve", playground and PLAYGROUND_SERVE_PAUSE or SERVE_PAUSE
  session.balls = { Ball.new() }
  session.rally:serve(playground)
end

local KINDS = { match = true, playground = true, attract = true }

---@class Session.Options
---@field kind Session.Kind
---@field sides Session.Side[]
---@field random fun(): number
---@field pickups? false      no Pick-ups, for the tests and the simulated Matches: every Match has them (ADR-0023)
---@field pickup_random? fun(): number the Pick-ups' own numbers, which it needs unless it has none

---@param options Session.Options
function Session.new(options)
  assert(KINDS[options.kind], "no such kind of Session")
  assert(options.pickups == false or options.pickup_random, "Pick-ups need random numbers of their own")
  local rally, playground = Rally.new(), options.kind == "playground"
  local session = setmetatable({
    kind = options.kind, sides = { options.sides[1], options.sides[2] }, random = options.random,
    paddles = { Paddle.new(-1), Paddle.new(1) },
    match = not playground and Match.new() or nil, rally = rally,
    court = Court.new(rally, { end_walls = playground }), opening = Opening.new({ serves = not playground }),
    pickups = Pickups.new({
      appear = options.pickups ~= false and not playground, random = options.pickup_random,
    }),
    serve_to = -1, hitstop = 0, finished = false,
  }, Session)
  new_serve(session)
  session.phase, session.phase_left = "opening", session.phase_left + session.opening:left()
  return session
end

local function launch(session, events)
  local ball = session.balls[1]
  session.phase = "rally"
  ball.vx = session.serve_to * session.rally.speed
  -- Two numbers in this order, as the Omarchy version draws them.
  local along = 0.6 + session.random() * 3.1
  ball.vz = along * (session.random() < 0.5 and -1 or 1)
  table.insert(events, { type = "served", ball = ball, side = session.serve_to })
end

local function step_paddle(paddle, input, dt, events)
  local outcome = paddle:step(input, dt)
  if outcome.began then table.insert(events, { type = "twist", paddle = paddle }) end
  if outcome.stepped > 0 then table.insert(events, { type = "wind_up", paddle = paddle, step = outcome.stepped }) end
  if outcome.swung then table.insert(events, { type = "swing", paddle = paddle }) end
  return outcome
end

-- Where `ball` is in the list, or nil if it's no longer in play.
local function index_of(balls, ball)
  for i, other in ipairs(balls) do
    if other == ball then return i end
  end
end

-- `ball` left the Court past `side`, which ends its Fire look. With another still in play it's a Lost Ball, and goes;
-- else the Rally is over. The Match scores either.
local function ball_left(session, ball, side, events)
  local match, player = session.match, side < 0 and 1 or 2
  ball.smashed = false
  if #session.balls > 1 then
    table.remove(session.balls, index_of(session.balls, ball))
    table.insert(events, {
      type = "lost_ball", ball = ball, player = player, side = side, z = ball.z, earned = match:lost_ball(player).earned,
    })
    return
  end
  local outcome = match:ball_left(player, session.rally.returns)
  session.phase, session.phase_left = "out", OUT_PAUSE
  session.serve_to = side
  session.pickups:end_rally(session)
  table.insert(events, {
    type = outcome.ace and "ace" or "miss", ball = ball, player = player, side = side, z = ball.z,
    earned = outcome.earned,
  })
end

-- The Paddles someone plays.
---@return Paddle[]
function Session:paddles_in_play()
  local paddles = {}
  for i, paddle in ipairs(self.paddles) do
    if self.sides[i] ~= "empty" then table.insert(paddles, paddle) end
  end
  return paddles
end

-- The player of a one-player Match, or nil for any other Session.
---@return integer?
function Session:only_player()
  local sides = self.sides
  if self.kind ~= "match" or sides[1] == sides[2] then return nil end
  return sides[1] == "player" and 1 or 2
end

-- Whether one step's events end a Rally: with a Miss or an Ace.
---@param events table[]
function Session.ended_rally(events)
  for _, event in ipairs(events) do
    if event.type == "miss" or event.type == "ace" then return true end
  end
  return false
end

-- Seconds until the next Serve of a Match, or nil with the Ball in play or none to come.
---@return number?
function Session:until_serve()
  if self.phase == "rally" or self.match and self.match.winner then return nil end
  return self.phase_left + (self.phase == "out" and SERVE_PAUSE or 0)
end

-- Only `ball` is still in play. Returns the other one, if there were two.
local function keep_only(session, ball)
  local other = session.balls[3 - index_of(session.balls, ball)]
  session.balls = { ball }
  return other
end

-- Whether each player has a Pick-up of this kind.
local function who_has(pickups, key)
  return { pickups:has(1, key), pickups:has(2, key) }
end

local let_go

-- A Paddle that's Staggered can't hold on to a Ball.
local function drop_held(session, paddle, events)
  for _, ball in ipairs(session.balls) do
    if ball:is_held_by(paddle) then let_go(session, ball, events) end
  end
end

-- What else the Court's events do, by their `type`.
local TAKES_IN = {
  ["return"] = function(session, _, event)
    if event.kind == "smash" then session.hitstop = SMASH_HITSTOP end
  end,
  shield_save = function(session, _, event) session.pickups:use(session, event.player, "shield") end,
  catch = function(session, _, event) session.pickups:use(session, event.paddle.player, "magnet") end,
  stagger = function(session, _, event, events) drop_held(session, event.paddle, events) end,
  end_wall = function(session, ball, event)
    session.pickups:end_effects(session)
    event.gone = keep_only(session, ball)
  end,
}

-- Takes in what the Court says happened to `ball`, and reports it, but for a Ball that left: that's an event of the Session's.
local function take_in(session, ball, court_events, events)
  for _, event in ipairs(court_events) do
    if event.type == "left" then
      ball_left(session, ball, event.side, events)
    else
      table.insert(events, event)
      local take = TAKES_IN[event.type]
      if take then take(session, ball, event, events) end
    end
  end
end

-- Lets go of a held Ball now, as the Paddle that holds it is now: a Plain Return, unless that Paddle swings.
function let_go(session, ball, events)
  take_in(session, ball, session.court:let_go(ball), events)
end

-- One step of a Ball in play. `strokes` is the outcome of each Paddle's step, nil for one no one plays.
local function play_ball(session, ball, inputs, strokes, dt, events)
  local court, held = session.court, ball.catch
  if not held then
    local shields, magnets = who_has(session.pickups, "shield"), who_has(session.pickups, "magnet")
    return take_in(session, ball, court:step(ball, session:paddles_in_play(), dt, shields, magnets), events)
  end
  court:carry(ball)
  local player = held.paddle.player
  if held:step(inputs[player], strokes[player] or {}, dt) then let_go(session, ball, events) end
end

-- One step of each Ball in play. Those a Ball before them took out of play don't move.
local function play_balls(session, inputs, strokes, dt, events)
  for _, ball in ipairs({ table.unpack(session.balls) }) do
    if index_of(session.balls, ball) then play_ball(session, ball, inputs, strokes, dt, events) end
  end
end

local function finish(session, events)
  session.finished = true
  local points, player = session.match:points(), session:only_player()
  table.insert(events, {
    type = "finished", winner = session.match.winner, points = points, highscore = player and points[player],
  })
end

-- What follows an Ace or a Miss: the end of the Match, or the next Serve.
local function after_out(session, events)
  if session.match.winner then return finish(session, events) end
  if session.match:is_extra_serve() then table.insert(events, { type = "extra_serve" }) end
  new_serve(session)
end

-- One rules step of `dt` with each player's input; returns its events. In a Smash's hitstop
-- nothing moves, and Fire and the directions go unread until it ends.
---@param inputs Paddle.Input[]
function Session:step(inputs, dt)
  local events = {}
  if self.finished then return events end
  for _, ball in ipairs(self.balls) do ball:hold() end
  for _, paddle in ipairs(self.paddles) do paddle:hold() end
  if self.hitstop > 0 then
    self.hitstop = self.hitstop - dt
    return events
  end
  if not self.opening:is_over() then self.opening:step(dt, events, self.balls[1]) end
  local strokes = {}
  if self.opening:paddles_are_in() then
    for _, paddle in ipairs(self:paddles_in_play()) do
      strokes[paddle.player] = step_paddle(paddle, inputs[paddle.player], dt, events)
    end
  end
  self.pickups:bring_back(self, dt, events)
  if self.phase == "rally" then
    play_balls(self, inputs, strokes, dt, events)
    if self.phase == "rally" then self.pickups:step(self, events) end
    return events
  end
  if self.phase == "opening" and self.opening:is_over() then self.phase = "serve" end
  self.phase_left = self.phase_left - dt
  if self.phase_left > 0 then return events end
  if self.phase == "serve" then launch(self, events) else after_out(self, events) end
  return events
end

local function only_in_playground(session)
  assert(session.kind == "playground", "only the Playground is run by hand")
end

-- The Playground's Serve again, whatever is going on: to the only player when there is one, else to
-- a random side, from a Serve's speed. It doesn't wait for the rest of an Opening.
function Session:serve_again()
  only_in_playground(self)
  local cyan, orange = self.sides[1] == "player", self.sides[2] == "player"
  if cyan ~= orange then
    self.serve_to = cyan and -1 or 1
  else
    self.serve_to = self.random() < 0.5 and -1 or 1
  end
  self.rally:set_steps(0)
  self.pickups:end_effects(self)
  new_serve(self)
end

-- Sets the Playground's speed in Speed steps. Balls in flight take it at once, but for one a Block slows. A held one
-- leaves at it.
---@param steps number
function Session:set_steps(steps)
  only_in_playground(self)
  local speed = self.rally:set_steps(steps)
  if self.phase ~= "rally" then return end
  for _, ball in ipairs(self.balls) do
    if not (ball.blocked or ball.catch) then ball.vx = ball.vx < 0 and -speed or speed end
  end
end

-- `who` plays `player`'s side of the Playground from now on. The Paddle stays where it is, stopped and
-- upright, and in play for the Court: a Ball resting against it stays one Side touch. One it holds leaves.
---@param player integer
---@param who Session.Side
function Session:change_hands(player, who)
  only_in_playground(self)
  self.sides[player] = who
  local paddle = self.paddles[player]
  paddle:release()
  for _, ball in ipairs(self.balls) do
    if ball:is_held_by(paddle) then ball.catch:run_out() end
  end
end

-- The kind of Pick-up that waits on the Playground's Net from now on, or none if `key` is nil.
---@param key? string
function Session:choose_pickup(key)
  only_in_playground(self)
  self.pickups:choose(key)
end

return Session
