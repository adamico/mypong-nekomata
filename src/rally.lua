-- A Rally's rules, shared by its Balls: its Speed steps and speed (ADR-0008), its Rally length and
-- each player's Returns, and every Return's kind and outgoing Ball. How a Ball looks, and who last
-- returned it, is kept on that Ball (src/ball.lua). Players are 1 (cyan, on the left,
-- returning towards +x) and 2 (orange).

local JsMath = require("src.js_math")

local clamp, sign = JsMath.clamp, JsMath.sign

---@class Rally
---@field steps number      its Speed steps
---@field speed number      its speed across the Court
---@field length integer    its Rally length
---@field returns integer[] each player's Returns
local Rally = {}
Rally.__index = Rally

Rally.SERVE_DX = 7.5
Rally.SMASH_STEP = 3.75
Rally.MAX_DX = 120
Rally.STAGGER_DX = Rally.SERVE_DX + 3 * Rally.SMASH_STEP
Rally.SMASH_GAIN = { 0.5, 1, 1.5 }
Rally.PLAYGROUND_MAX_STEPS = 20
Rally.BLOCK_FACTOR = 0.5
Rally.RETURN_MAX_ANGLE = math.pi / 3

local RETURN_DY = { -15, -10, -5, -1.25, 1.25, 5, 10, 15 }
local ENGLISH, ENGLISH_CLAMP = 0.5, 15

function Rally.new()
  return setmetatable({ steps = 0, speed = Rally.SERVE_DX, length = 0, returns = { 0, 0 } }, Rally)
end

-- The segment, 1 top to 8 bottom, at a place along the face, -1 (top end) to 1 (bottom end).
---@param at number
---@return integer
function Rally.segment_at(at)
  return clamp(math.floor((at + 1) / 2 * 8), 0, 7) + 1
end

-- The angle a Plain Return puts on the Ball along the face, from the segment it struck (1 top
-- to 8 bottom) and the Paddle's speed along the Court (its English).
function Rally.english_on_face(segment, paddle_vz)
  return clamp(RETURN_DY[segment] + paddle_vz * ENGLISH, -ENGLISH_CLAMP, ENGLISH_CLAMP)
end

-- The Ball's speed along the Court for a Return leaving at `across` speed across it, `on_face`
-- along a face turned by `face_angle`: only the angle changes, held within RETURN_MAX_ANGLE of
-- straight across (ADR-0011).
function Rally.return_vz(across, on_face, face_angle)
  return across * math.tan(clamp(math.atan(on_face, across) + face_angle, -Rally.RETURN_MAX_ANGLE, Rally.RETURN_MAX_ANGLE))
end

-- The speed across the Court at so many Speed steps.
local function speed_at(steps)
  return math.min(Rally.SERVE_DX + steps * Rally.SMASH_STEP, Rally.MAX_DX)
end

local function put_steps(rally, steps)
  rally.steps, rally.speed = steps, speed_at(steps)
end

-- The speed a Smash wound up `wound` Twist steps would take the Rally to.
---@param wound integer
function Rally:smash_speed(wound)
  return speed_at(self.steps + Rally.SMASH_GAIN[wound])
end

-- `player` returned `ball`.
local function count(rally, ball, player)
  ball.returned_by, ball.saved_by = player, nil
  rally.length = rally.length + 1
  rally.returns[player] = rally.returns[player] + 1
end

local function start_again(rally)
  rally.length, rally.returns = 0, { 0, 0 }
end

-- Whether a Smashed Ball at this speed across the Court Staggers.
local function is_staggering(speed)
  return speed >= Rally.STAGGER_DX - 0.01
end

-- A Smash now would Stagger whatever meets it with a Plain Return or a Paddle's side.
function Rally:smashes_stagger()
  return is_staggering(self.speed)
end

-- `ball` as it flies now would Stagger a Paddle meeting it with a Plain Return or its side. That's by its own speed:
-- with two Balls, a Smash of the other may have sped the Rally up since.
---@param ball Ball
function Rally.staggers(ball)
  return ball.smashed and is_staggering(math.abs(ball.vx))
end

-- A new Serve: no Returns yet. A Match starts again from a Serve's speed, the Playground
-- keeps the speed it was set to.
function Rally:serve(keep_speed)
  start_again(self)
  if not keep_speed then put_steps(self, 0) end
end

-- The Playground's speed, set by hand in Speed steps; returns the Rally's new speed.
function Rally:set_steps(steps)
  put_steps(self, clamp(steps, 0, Rally.PLAYGROUND_MAX_STEPS))
  return self.speed
end

-- `ball` met a Playground end Wall: its look ends, no one has returned it, and the Rally length
-- starts again. Returns the Rally's speed, for it to go back at.
function Rally:wall_bounce(ball)
  start_again(self)
  ball:end_look()
  ball.returned_by, ball.saved_by = nil, nil
  return self.speed
end

-- `player`'s Paddle touched `ball` with its side: a Return that never speeds the Rally up
-- (ADR-0013). Whether it Staggers is for the Court to ask before the touch turns the Ball.
function Rally:side_touch(ball, player)
  ball:end_look()
  count(self, ball, player)
end

---@class Rally.FaceTouch
---@field player integer
---@field at number          where along the face, -1 (top end) to 1 (bottom end)
---@field swinging? boolean  in a Swing's forward swing
---@field face? integer      the side its face is turned to, -1 or 1
---@field wound? integer     how far it was wound up, in Twist steps
---@field paddle_vz? number  its speed along the Court
---@field face_angle? number how far its face is turned
---@field incoming? number   the Ball's speed across the Court

-- `touch.player`'s Paddle met `ball` on its face. The forward swing Smashes off the Backward
-- half and Blocks off the Forward half (ADR-0012). Returns the Return's `kind`, how the Ball
-- leaves (`vx`, `vz`), a Smash's `wound` and whether it `staggers` the Paddle.
---@param ball Ball
---@param touch Rally.FaceTouch
function Rally:face_return(ball, touch)
  local at, face = touch.at, touch.face or 0
  local incoming = touch.incoming or self.speed
  local kind = "plain"
  if touch.swinging then kind = JsMath.first_nonzero(sign(at), face) == face and "smash" or "block" end
  local outcome = { kind = kind, staggers = kind == "plain" and Rally.staggers(ball), wound = 0 }
  ball:end_look()
  local across, on_face = nil, 0
  if kind == "plain" then
    across = self.speed
    on_face = Rally.english_on_face(Rally.segment_at(at), touch.paddle_vz or 0)
  elseif kind == "smash" then
    outcome.wound = JsMath.first_nonzero(touch.wound or 0, 1)
    put_steps(self, self.steps + Rally.SMASH_GAIN[outcome.wound])
    across = self.speed
    ball.smashed = true
  else
    across = math.max(Rally.SERVE_DX, incoming * Rally.BLOCK_FACTOR)
    ball.blocked = true
  end
  outcome.vx = (touch.player == 1 and 1 or -1) * across
  outcome.vz = Rally.return_vz(across, on_face, touch.face_angle or 0)
  count(self, ball, touch.player)
  return outcome
end

return Rally
