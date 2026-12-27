-- A Rally's rules: its Speed steps and speed (ADR-0008), its Rally length and each
-- player's Returns, the Fire look and a Block's slowness, and every Return's kind and
-- outgoing Ball. Players are 1 (cyan, on the left, returning towards +x) and 2 (orange).

local JsMath = require("src.js_math")

local clamp, sign = JsMath.clamp, JsMath.sign

---@class Rally
---@field steps number      its Speed steps
---@field speed number      its speed across the Court
---@field length integer    its Rally length
---@field returns integer[] each player's Returns
---@field smashed boolean   the Ball flies with the Fire look
---@field blocked boolean   the Ball flies slowed by a Block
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
  return setmetatable({
    steps = 0, speed = Rally.SERVE_DX, length = 0, returns = { 0, 0 }, smashed = false, blocked = false,
  }, Rally)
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

local function put_steps(rally, steps)
  rally.steps = steps
  rally.speed = math.min(Rally.SERVE_DX + steps * Rally.SMASH_STEP, Rally.MAX_DX)
end

local function end_look(rally)
  rally.smashed, rally.blocked = false, false
end

local function count(rally, player)
  rally.length = rally.length + 1
  rally.returns[player] = rally.returns[player] + 1
end

local function start_again(rally)
  rally.length, rally.returns = 0, { 0, 0 }
  end_look(rally)
end

-- A Smash now would Stagger whatever meets it with a Plain Return or a Paddle's side.
function Rally:smashes_stagger()
  return self.speed >= Rally.STAGGER_DX - 0.01
end

-- The Ball as it flies now would Stagger a Paddle meeting it with a Plain Return or its side.
function Rally:staggers()
  return self.smashed and self:smashes_stagger()
end

-- A new Serve: no Returns yet and no look. A Match starts again from a Serve's speed, the
-- Playground keeps the speed it was set to.
function Rally:serve(keep_speed)
  start_again(self)
  if not keep_speed then put_steps(self, 0) end
end

-- The Playground's speed, set by hand in Speed steps; returns the Rally's new speed.
function Rally:set_steps(steps)
  put_steps(self, clamp(steps, 0, Rally.PLAYGROUND_MAX_STEPS))
  return self.speed
end

-- The Ball met a Playground end Wall: the look ends and the Rally length starts again. It goes
-- back at the Rally's speed, returned.
function Rally:wall_bounce()
  start_again(self)
  return self.speed
end

-- The Ball left the Court: the Fire look ends.
function Rally:ball_left()
  self.smashed = false
end

-- `player`'s Paddle touched the Ball with its side: a Return that never speeds the Rally up
-- (ADR-0013).
function Rally:side_touch(player)
  local outcome = { staggers = self:staggers() }
  end_look(self)
  count(self, player)
  return outcome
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

-- `touch.player`'s Paddle met the Ball on its face. The forward swing Smashes off the Backward
-- half and Blocks off the Forward half (ADR-0012). Returns the Return's `kind`, how the Ball
-- leaves (`vx`, `vz`), a Smash's `wound` and whether it `staggers` the Paddle.
---@param touch Rally.FaceTouch
function Rally:face_return(touch)
  local at, face = touch.at, touch.face or 0
  local incoming = touch.incoming or self.speed
  local kind = "plain"
  if touch.swinging then kind = JsMath.first_nonzero(sign(at), face) == face and "smash" or "block" end
  local outcome = { kind = kind, staggers = kind == "plain" and self:staggers(), wound = 0 }
  end_look(self)
  local across, on_face = nil, 0
  if kind == "plain" then
    across = self.speed
    local segment = clamp(math.floor((at + 1) / 2 * 8), 0, 7) + 1
    on_face = Rally.english_on_face(segment, touch.paddle_vz or 0)
  elseif kind == "smash" then
    outcome.wound = JsMath.first_nonzero(touch.wound or 0, 1)
    put_steps(self, self.steps + Rally.SMASH_GAIN[outcome.wound])
    across = self.speed
    self.smashed = true
  else
    across = math.max(Rally.SERVE_DX, incoming * Rally.BLOCK_FACTOR)
    self.blocked = true
  end
  outcome.vx = (touch.player == 1 and 1 or -1) * across
  outcome.vz = Rally.return_vz(across, on_face, touch.face_angle or 0)
  count(self, touch.player)
  return outcome
end

return Rally
