-- The Court's rules for one Rally: each step moves a Ball against the Walls and the Paddles
-- in play, the Shields and the Magnets, asks the Rally about every Return, and returns what happened as events. With
-- `end_walls` (the Playground) the Ball bounces off both ends instead of leaving the Court.
--
-- It remembers nothing of a Ball: that's all in src/ball.lua. The events, by `type`, each with its `ball`:
--   wall       at `x`, `z`
--   end_wall   at its `side` and `z`
--   return     by `paddle`, of a `kind` ("plain", "smash" or "block"), `wound`, at `x`, `z`
--   side_touch by `paddle`, `first` once per touch, at `x`, `z`, pushed towards `nx`, `nz`
--   stagger    of `paddle`
--   shield_save by `player`'s Shield, at its `side` and `z`
--   catch      on `paddle`'s face by its player's Magnet, at `x`, `z`
--   let_go     by `paddle` of the Ball it caught; its `return` comes next
--   left       past `side`

local Catch = require("src.catch")
local JsMath = require("src.js_math")
local Measures = require("src.measures")
local Rally = require("src.rally")

local clamp, sign, hypot, first_nonzero = JsMath.clamp, JsMath.sign, JsMath.hypot, JsMath.first_nonzero
local HALF_W, HALF_H, EDGE_X = Measures.HALF_W, Measures.HALF_H, Measures.EDGE_X
local BALL_R, PADDLE_X = Measures.BALL_R, Measures.PADDLE_X
local PADDLE_W, CAPSULE_R = Measures.PADDLE_W, Measures.CAPSULE_R

local BALL_TOP, BALL_BOTTOM = -Measures.BALL_MAX_Z, Measures.BALL_MAX_Z
local SIDE_PUSH = 0.35

---@class Court
---@field rally Rally
---@field end_walls boolean
local Court = {}
Court.__index = Court

function Court.new(rally, options)
  return setmetatable({ rally = rally, end_walls = options ~= nil and options.end_walls == true }, Court)
end

-- Staggers a Paddle, as a Return or a Side touch of a fast enough Ball does.
local function stagger(paddle, ball, events)
  paddle:stagger()
  table.insert(events, { type = "stagger", paddle = paddle, ball = ball })
end

-- From the nearest point of a Paddle's body line to the Ball: across, along and how far.
local function from_body(ball, paddle)
  local px = paddle.side * PADDLE_X
  local rot = paddle:rot()
  local ax, az = math.sin(rot), math.cos(rot)
  local half = paddle:capsule_half()
  local along = clamp((ball.x - px) * ax + (ball.z - paddle.z) * az, -half, half)
  local nx, nz = ball.x - (px + ax * along), ball.z - (paddle.z + az * along)
  return nx, nz, hypot(nx, nz)
end

local TOUCH, CLEAR = BALL_R + CAPSULE_R, 0.02 -- how near the Ball touches that line, and how much further it's clear of it

-- `paddle` has just grown: the Balls it now lies over fly through it until they're clear, as its change of length is
-- never a touch by itself.
---@param paddle Paddle
---@param balls Ball[]
function Court.grown_over(paddle, balls)
  for _, ball in ipairs(balls) do
    local _, _, dist = from_body(ball, paddle)
    if dist < TOUCH + CLEAR then ball.touching[paddle] = "grown" end
  end
end

-- A touch of a Paddle's body, its capsule turned as drawn, where the face test can't see it: the
-- Ball against a Paddle's ends or sides, or a Paddle driven onto a Ball beside it. The touch is a
-- Return (ADR-0013): the Ball deflects off the surface, carried along by SIDE_PUSH of the Paddle's
-- shove, and is never left stalled across the Court or pushed through a Wall. Every step the Ball
-- pushes against the Paddle is a side_touch event; only the first is counted by the Rally.
local function side_touch(court, ball, paddle, events)
  local s = paddle.side
  local px = s * PADDLE_X
  local lx, lz = paddle:to_local(ball.x, ball.z)
  if ball.vx * s > 0 and lx * s < -PADDLE_W / 2 - BALL_R * 0.25 and math.abs(lz) <= paddle.half_h + BALL_R then return end
  local nx, nz, dist = from_body(ball, paddle)
  local reach = TOUCH
  if dist >= reach + CLEAR then
    ball.touching[paddle] = nil
    return
  end
  if dist >= reach or ball.touching[paddle] == "grown" then return end
  if dist < 1e-6 then
    nx, nz = -s, 0
  else
    nx, nz = nx / dist, nz / dist
  end
  ball.x = ball.x + nx * (reach - dist)
  ball.z = ball.z + nz * (reach - dist)
  if ball.z < BALL_TOP or ball.z > BALL_BOTTOM then
    ball.z = clamp(ball.z, BALL_TOP, BALL_BOTTOM)
    nx, nz = first_nonzero(sign(ball.x - px), -s), 0
    ball.x = px + nx * reach
  end
  local speed_before, staggers = hypot(ball.vx, ball.vz), Rally.staggers(ball)
  local rz = ball.vz - paddle.vz
  local dot = ball.vx * nx + rz * nz
  if dot < 0 then
    ball.vx = ball.vx - 2 * dot * nx
    ball.vz = rz - 2 * dot * nz + paddle.vz
  end
  local push = math.max(0, paddle.vz * nz) * SIDE_PUSH
  local speed = math.max(speed_before, Rally.SERVE_DX * 0.5) + push
  local min_vx = speed * 0.4
  local speed_after = hypot(ball.vx, ball.vz)
  if speed_after > speed then
    ball.vx = ball.vx * (speed / speed_after)
    ball.vz = ball.vz * (speed / speed_after)
  end
  if math.abs(ball.vx) < min_vx then
    local now = math.max(hypot(ball.vx, ball.vz), min_vx)
    ball.vx = first_nonzero(sign(nx), sign(ball.vx), -s) * min_vx
    ball.vz = first_nonzero(sign(ball.vz), sign(nz), 1) * math.sqrt(now * now - min_vx * min_vx)
  end
  if dot < 0 or nz == 0 then
    local first = not ball.touching[paddle]
    table.insert(events, {
      type = "side_touch", ball = ball, paddle = paddle, first = first,
      x = ball.x - nx * BALL_R, z = ball.z - nz * BALL_R, nx = nx, nz = nz,
    })
    if first then
      ball.touching[paddle] = true
      court.rally:side_touch(ball, paddle.player)
      if staggers then stagger(paddle, ball, events) end
    end
  end
end

-- The Playground's end Wall at `side`: the Ball bounces back at the Rally's speed, as the Rally
-- starts again.
local function end_wall(court, ball, side, events)
  ball.x = 2 * side * (HALF_W - BALL_R) - ball.x
  ball.vx = -side * court.rally:wall_bounce(ball)
  table.insert(events, { type = "end_wall", ball = ball, side = side, z = ball.z })
end

-- `player`'s Shield, at the very end of their side: the Ball keeps its angle, mirrored, at the Rally's speed across
-- the Court. It's no Return, so the Rally counts nothing. The Ball then flies through that player's Paddle, which
-- is often still right behind the Ball it missed.
local function shield_save(court, ball, player, events)
  local side, speed = player == 1 and -1 or 1, court.rally.speed
  ball.x = 2 * side * (HALF_W - BALL_R) - ball.x
  ball.vx, ball.vz = -side * speed, ball.vz * speed / math.abs(ball.vx)
  ball:end_look()
  ball.saved_by = player
  table.insert(events, { type = "shield_save", ball = ball, player = player, side = side, z = ball.z })
end

-- The player whose Shield the Ball has reached, if any.
local function shield_reached(ball, shields)
  local player = ball.vx < 0 and 1 or 2
  return shields[player] and math.abs(ball.x) > HALF_W - BALL_R and ball.x * ball.vx > 0 and player or nil
end

-- The Paddles `ball` can touch: all those in play, but the one a Shield save sends it back through.
local function without_saved(ball, paddles)
  if not ball.saved_by then return paddles end
  local others = {}
  for _, paddle in ipairs(paddles) do
    if paddle.player ~= ball.saved_by then table.insert(others, paddle) end
  end
  return others
end

-- The face test, in the Paddle's turned frame: a Return when the Ball's leading edge crosses the
-- face (the side towards the Net) along its length, a Ball's radius past either end included. The
-- Ball's and the face's places before and after the step are compared, so a face swung onto the
-- Ball counts as well as a Ball flying onto it. Puts the Ball on the face and returns where along
-- it the Ball touched, or nil.
local function face_hit(ball, paddle, x_before, z_before)
  local s = paddle.side
  if ball.vx * s <= 0 then return nil end
  local lx_before = paddle:to_local(x_before, z_before, paddle.prev_z, paddle.prev_rot)
  local lx, lz = paddle:to_local(ball.x, ball.z)
  local before, after = lx_before * s + BALL_R + PADDLE_W / 2, lx * s + BALL_R + PADDLE_W / 2
  if not (before <= 0 and after > 0 and math.abs(lz) <= paddle.half_h + BALL_R) then return nil end
  ball.x, ball.z = paddle:from_local(-s * (PADDLE_W / 2 + BALL_R), lz)
  return lz
end

-- The Return of a Ball that met the face `along` from its centre, as the Rally rules it: the Ball
-- leaves as the Rally says, and a Paddle the Return Staggers is Staggered.
local function face_return(court, ball, paddle, along, incoming, events)
  local stroke = paddle.stroke
  local outcome = court.rally:face_return(ball, {
    player = paddle.player, at = along / (paddle.half_h + BALL_R), swinging = stroke:is_swinging(), face = stroke.face,
    wound = stroke.wound, paddle_vz = paddle.vz, face_angle = paddle.side * paddle:rot(), incoming = incoming,
  })
  ball.vx, ball.vz = outcome.vx, outcome.vz
  table.insert(events, {
    type = "return", ball = ball, paddle = paddle, kind = outcome.kind, wound = outcome.wound, x = ball.x, z = ball.z,
  })
  if outcome.staggers then stagger(paddle, ball, events) end
end

-- Whether a Ball that met `paddle`'s face is caught, by a player who has a Magnet: one that would be a Plain Return, unless
-- it Staggers the Paddle.
local function is_caught(ball, paddle, magnets)
  return magnets ~= nil and magnets[paddle.player] and not paddle.stroke:is_swinging() and not Rally.staggers(ball)
end

-- Moves a held Ball along with its Paddle. Returns where along the face it is.
---@param ball Ball
---@return number along
function Court:carry(ball)
  local along
  ball.x, ball.z, along = ball.catch:place()
  return along
end

-- It's no Return until it's let go of, but it ends the Ball's look as any touch does.
local function catch(court, ball, paddle, along, events)
  ball.catch = Catch.new(paddle, along, math.abs(ball.vx))
  ball.vx, ball.vz = 0, 0
  ball:end_look()
  court:carry(ball)
  table.insert(events, { type = "catch", ball = ball, paddle = paddle, x = ball.x, z = ball.z })
end

-- Lets go of a held Ball: it leaves from where it's on the face, as a Ball that met it there and now would. Returns the
-- events. A Swing may overtake the Ball and push it on, which is no touch of its own.
---@param ball Ball
function Court:let_go(ball)
  local held, along = ball.catch, self:carry(ball)
  ball.catch = nil
  ball.touching[held.paddle] = true
  local events = { { type = "let_go", ball = ball, paddle = held.paddle } }
  face_return(self, ball, held.paddle, along, held.incoming, events)
  return events
end

-- A Paddle not in play forgets its touch.
local function forget_absent(touching, paddles_in_play)
  local in_play = {}
  for _, paddle in ipairs(paddles_in_play) do in_play[paddle] = true end
  for paddle in pairs(touching) do
    if not in_play[paddle] then touching[paddle] = nil end
  end
end

-- Moves a Ball that isn't held for `dt` against the Walls, the Paddles in play, the Shields and the Magnets; returns the
-- step's events.
---@param ball Ball
---@param paddles_in_play Paddle[]
---@param shields? boolean[] whether each player has one
---@param magnets? boolean[] the same
function Court:step(ball, paddles_in_play, dt, shields, magnets)
  paddles_in_play = without_saved(ball, paddles_in_play)
  local events = {}
  local x_before, z_before = ball.x, ball.z
  forget_absent(ball.touching, paddles_in_play)
  ball.x = ball.x + ball.vx * dt
  ball.z = ball.z + ball.vz * dt
  if ball.z < BALL_TOP or ball.z > BALL_BOTTOM then
    local s = ball.z < BALL_TOP and -1 or 1
    ball.z = 2 * (s < 0 and BALL_TOP or BALL_BOTTOM) - ball.z
    ball.vz = -s * math.abs(ball.vz)
    table.insert(events, { type = "wall", ball = ball, x = ball.x, z = s * HALF_H })
  end
  for _, paddle in ipairs(paddles_in_play) do
    local along = face_hit(ball, paddle, x_before, z_before)
    if along then
      if is_caught(ball, paddle, magnets) then
        catch(self, ball, paddle, along, events)
      else
        face_return(self, ball, paddle, along, math.abs(ball.vx), events)
      end
      return events
    end
  end
  for _, paddle in ipairs(paddles_in_play) do side_touch(self, ball, paddle, events) end
  local saver = shields and shield_reached(ball, shields)
  if saver then
    shield_save(self, ball, saver, events)
    return events
  end
  if self.end_walls then
    if ball.x < -HALF_W + BALL_R then
      end_wall(self, ball, -1, events)
    elseif ball.x > HALF_W - BALL_R then
      end_wall(self, ball, 1, events)
    end
    return events
  end
  if ball.x < -EDGE_X then
    table.insert(events, { type = "left", ball = ball, side = -1 })
  elseif ball.x > EDGE_X then
    table.insert(events, { type = "left", ball = ball, side = 1 })
  end
  return events
end

return Court
