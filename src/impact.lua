-- The weight of a Return, a Wall bounce or a Miss: turns the Session's events into sparks, ripples and shake, and into how a
-- Paddle squashes, gives way and grows. It only reads the Session. Its state is the `impact` table from
-- `Impact.new`, kept in `State`.

local Colours = require("src.colours")
local Growth = require("src.growth")
local Measures = require("src.measures")
local Ripples = require("src.ripples")
local Sparks = require("src.sparks")
local Trail = require("src.trail")
local View = require("src.view")

local Impact = {}

local FIRE = { Colours.ORANGE, Colours.YELLOW, Colours.ORANGE, Colours.RED }
local WALL = { Colours.WALL }
local SHARDS = { Colours.WHITE }
local SQUASH_T, GIVE_T, FLASH_T = 0.2, 0.28, 0.07 -- seconds
local QUARTER = math.pi / 2
-- How long each shake lasts, in seconds, and how far it goes, in pixels: a Smash's by its wind-up.
local SMASH_SHAKES = { { 0.16, 2 }, { 0.2, 3 }, { 0.26, 4.5 } }
local STAGGER_SHAKE, MISS_SHAKE, SAVE_SHAKE = { 0.28, 3.5 }, { 0.35, 4.5 }, { 0.2, 2.5 }

function Impact.new()
  return {
    sparks = {}, ripples = {}, trails = {}, flashes = {}, shaking = { left = 0, most = 0 },
    paddles = { { squash = 0, give = 0, growth = Growth.new() }, { squash = 0, give = 0, growth = Growth.new() } },
  }
end

-- Shakes the screen, unless it's still shaking harder: the engine keeps only the latest strength.
local function shake(impact, how)
  local duration, most = how[1], how[2]
  local shaking = impact.shaking
  if shaking.left > 0 and shaking.most * shaking.left / shaking.duration > most then return end
  impact.shaking = { left = duration, duration = duration, most = most }
  effect.screen_shake(duration, most)
end

local function squash(impact, paddle, amount)
  local look = impact.paddles[paddle.player]
  look.squash = math.max(look.squash, amount)
end

-- The angle from a Paddle's face towards the Net.
local function off_the_face(paddle)
  return paddle.side < 0 and 0 or math.pi
end

local function colour_of(paddle)
  return View.PADDLE_COLOURS[paddle.player]
end

-- A Return's look, by its kind.
local RETURNS = {
  plain = function(impact, event)
    local paddle = event.paddle
    squash(impact, paddle, 0.7)
    Ripples.start(impact.ripples, event.x, event.z, 22, colour_of(paddle))
    Sparks.throw(impact.sparks, {
      x = event.x, z = event.z, count = 10, colours = { colour_of(paddle) }, speed = 16, life = 0.35,
      towards = off_the_face(paddle), spread = 1.2,
    })
  end,
  smash = function(impact, event)
    local paddle, wound = event.paddle, event.wound
    squash(impact, paddle, 0.7 + wound * 0.2)
    shake(impact, SMASH_SHAKES[wound])
    table.insert(impact.flashes, { x = event.x, z = event.z, r = 9 + wound * 3, left = FLASH_T })
    Ripples.start(impact.ripples, event.x, event.z, 34 + wound * 8, colour_of(paddle))
    Sparks.throw(impact.sparks, {
      x = event.x, z = event.z, count = 12 + wound * 12, colours = FIRE, speed = 20 + wound * 8, life = 0.55,
      towards = off_the_face(paddle), spread = 1.4,
    })
  end,
  -- It soaks the hit up: no sparks.
  block = function(impact, event)
    impact.paddles[event.paddle.player].give = 1
    Ripples.start(impact.ripples, event.x, event.z, 16, Colours.GREY)
  end,
}

-- A Ball left the Court: sparks fly back in, in the colour of the player it went for.
local function ball_left(impact, event)
  local x, colour = event.side * Measures.HALF_W, View.PADDLE_COLOURS[3 - event.player]
  shake(impact, MISS_SHAKE)
  Ripples.start(impact.ripples, x, event.z, 50, colour)
  Sparks.throw(impact.sparks, {
    x = x, z = event.z, count = 50, colours = { colour }, speed = 36, life = 0.8,
    towards = event.side < 0 and 0 or math.pi, spread = QUARTER,
  })
end

-- What each event looks like, by its `type`. The others show nothing here.
local LOOKS = {
  paddles_in = function(impact, _, session)
    for _, paddle in ipairs(session:paddles_in_play()) do
      Sparks.throw(impact.sparks, {
        x = paddle.side * Measures.PADDLE_X, z = paddle.z, count = 10, colours = { colour_of(paddle) }, speed = 14,
        life = 0.4,
      })
    end
  end,
  ball_in = function(impact, event)
    Ripples.start(impact.ripples, event.ball.x, event.ball.z, 20, Colours.WHITE)
  end,
  wall = function(impact, event)
    Ripples.start(impact.ripples, event.x, event.z, 18, Colours.WALL)
    Sparks.throw(impact.sparks, {
      x = event.x, z = event.z, count = 6, colours = WALL, speed = 12, life = 0.3,
      towards = event.z < 0 and QUARTER or -QUARTER, spread = 1.2,
    })
  end,
  end_wall = function(impact, event)
    local x = event.side * Measures.HALF_W
    Ripples.start(impact.ripples, x, event.z, 18, Colours.WALL)
    Sparks.throw(impact.sparks, {
      x = x, z = event.z, count = 6, colours = WALL, speed = 12, life = 0.3,
      towards = event.side < 0 and 0 or math.pi, spread = 1.2,
    })
    local gone = event.gone
    if gone then Ripples.start(impact.ripples, gone.x, gone.z, 20, Colours.WHITE) end
  end,
  shield_save = function(impact, event)
    local x, colour = event.side * Measures.HALF_W, View.PADDLE_COLOURS[event.player]
    shake(impact, SAVE_SHAKE)
    Ripples.start(impact.ripples, x, event.z, 50, colour)
    Sparks.throw(impact.sparks, {
      x = x, z = event.z, count = 30, colours = { colour, Colours.WHITE }, speed = 24, life = 0.5,
      towards = event.side < 0 and 0 or math.pi, spread = QUARTER,
    })
  end,
  pickup_appeared = function(impact, event) Ripples.start(impact.ripples, 0, event.z, 30, Colours.YELLOW) end,
  pickup_collected = function(impact, event)
    local colour = View.PADDLE_COLOURS[event.player]
    Ripples.start(impact.ripples, 0, event.z, 44, colour)
    Sparks.throw(impact.sparks, { x = 0, z = event.z, count = 24, colours = { colour }, speed = 20, life = 0.5 })
  end,
  catch = function(impact, event)
    squash(impact, event.paddle, 0.4)
    Ripples.start(impact.ripples, event.x, event.z, 26, Colours.MAGENTA)
  end,
  ["return"] = function(impact, event) RETURNS[event.kind](impact, event) end,
  side_touch = function(impact, event)
    if not event.first then return end
    squash(impact, event.paddle, 0.4)
    Ripples.start(impact.ripples, event.x, event.z, 14, colour_of(event.paddle))
    Sparks.throw(impact.sparks, {
      x = event.x, z = event.z, count = 6, colours = { colour_of(event.paddle) }, speed = 14, life = 0.3,
      towards = math.atan(event.nz, event.nx), spread = 0.9,
    })
  end,
  stagger = function(impact, event)
    local paddle = event.paddle
    local x = paddle.side * Measures.PADDLE_X
    shake(impact, STAGGER_SHAKE)
    Ripples.start(impact.ripples, x, paddle.z, 44, Colours.WHITE)
    Sparks.throw(impact.sparks, { x = x, z = paddle.z, count = 16, colours = SHARDS, speed = 22, life = 0.4 })
  end,
  ace = ball_left,
  miss = ball_left,
  lost_ball = ball_left,
}

-- A Smashed Ball sheds embers all along its way.
local function shed_embers(impact, session)
  if session.phase ~= "rally" or session.hitstop > 0 then return end
  for _, ball in ipairs(session.balls) do
    if ball.smashed then
      Sparks.throw(impact.sparks, {
        x = ball.x, z = ball.z, count = 1, colours = FIRE, speed = 5, life = 0.45,
        drift_x = ball.vx * 0.15, drift_z = ball.vz * 0.15,
      })
    end
  end
end

-- Takes in the events of one step of `session`, just after it.
function Impact.react(impact, events, session)
  for _, event in ipairs(events) do
    local look = LOOKS[event.type]
    if look then look(impact, event, session) end
  end
  for player, paddle in ipairs(session.paddles) do Growth.follow(impact.paddles[player].growth, paddle) end
  Trail.follow(impact.trails, session)
  shed_embers(impact, session)
end

-- One frame of `dt`.
function Impact.update(impact, dt)
  Sparks.update(impact.sparks, dt)
  Ripples.update(impact.ripples, dt)
  impact.shaking.left = math.max(0, impact.shaking.left - dt)
  for _, look in ipairs(impact.paddles) do
    look.squash = math.max(0, look.squash - dt / SQUASH_T)
    look.give = math.max(0, look.give - dt / GIVE_T)
    Growth.update(look.growth, dt)
  end
  for i = #impact.flashes, 1, -1 do
    local flash = impact.flashes[i]
    flash.left = flash.left - dt
    if flash.left <= 0 then table.remove(impact.flashes, i) end
  end
end

-- What lies under the Walls and the pieces in play, `blend` of the last step. `time` is how long the game has run.
function Impact.draw_under(impact, blend, time)
  Ripples.draw(impact.ripples)
  Trail.draw(impact.trails, blend, time)
end

-- What flies over them.
function Impact.draw_over(impact)
  for _, flash in ipairs(impact.flashes) do
    local x, y = View.to_screen(flash.x, flash.z)
    gfx.circ_fill(x, y, flash.r * flash.left / FLASH_T, Colours.WHITE)
  end
  Sparks.draw(impact.sparks)
end

return Impact
